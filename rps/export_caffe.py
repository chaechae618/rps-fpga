"""
Export the trained PyTorch model as a Caffe float model + a ready-to-run Vitis-AI 1.2.1 package
(rps_resnet18/, same layout as mnist_resnet18/), then verify the .caffemodel with OpenCV DNN.

BatchNorm is folded into the convolutions (conv bias_term: true), i.e. the graph is exactly the
kit's quantize/deploy.prototxt with 4 outputs - only layer types vai_q_caffe/vai_c_caffe and the
Zynq-7000 DPU already handled for the MNIST example.

No Caffe installation is needed: the .caffemodel protobuf is written directly (only the
NetParameter/LayerParameter/BlobProto fields Caffe reads for weights).

  python export_caffe.py [--ckpt runs/best.pt]
"""
import argparse
import glob
import os
import random
import shutil
import struct

import cv2
import numpy as np
import torch

from common import CLASSES, DATA, INPUT, KIT, PKG, RUNS, softmax
from model import CaffeResNet18

NET = "rps_resnet18"


# ----------------------------------------------------------------------------- protobuf writer
def _varint(n):
    out = bytearray()
    while True:
        b = n & 0x7F
        n >>= 7
        out.append(b | (0x80 if n else 0))
        if not n:
            return bytes(out)


def _ld(field, payload):            # length-delimited field
    return _varint(field << 3 | 2) + _varint(len(payload)) + payload


def _blob(arr):
    arr = np.ascontiguousarray(arr, np.float32)
    shape = _ld(1, b"".join(_varint(d) for d in arr.shape))          # BlobShape.dim (packed)
    return _ld(7, shape) + _ld(5, arr.tobytes())                      # BlobProto.shape, .data


def _layer(name, ltype, blobs):
    body = _ld(1, name.encode()) + _ld(2, ltype.encode())
    for b in blobs:
        body += _ld(7, _blob(b))                                      # LayerParameter.blobs
    return _ld(100, body)                                             # NetParameter.layer


# ----------------------------------------------------------------------------- graph
def fold(cbn):
    """conv(no bias) + BN(eval)  ->  conv weight, bias"""
    w = cbn.conv.weight.detach().double()
    bn = cbn.bn
    s = bn.weight.detach().double() / torch.sqrt(bn.running_var.double() + bn.eps)
    return ((w * s.view(-1, 1, 1, 1)).float().numpy(),
            (bn.bias.detach().double() - bn.running_mean.double() * s).float().numpy())


def graph(model):
    """Yields (name, type, bottoms, top, params, blobs) in Caffe order and naming."""
    def conv(name, bottom, cbn):
        c = cbn.conv
        w, b = fold(cbn)
        p = dict(num_output=c.out_channels, bias_term="true", pad=c.padding[0],
                 kernel_size=c.kernel_size[0], stride=c.stride[0])
        return (name, "Convolution", [bottom], name, ("convolution_param", p), [w, b])

    def relu(name, top):
        return (name, "ReLU", [top], top, None, [])

    yield conv("conv1", "data", model.conv1)
    yield relu("conv1_relu", "conv1")
    yield ("pool1", "Pooling", ["conv1"], "pool1", ("pooling_param", dict(pool="MAX", kernel_size=3, stride=2)), [])
    x = "pool1"
    for blk in model.blocks:
        n = blk.name
        if blk.branch1 is not None:
            yield conv(f"{n}_branch1", x, blk.branch1)
            short = f"{n}_branch1"
        else:
            short = x
        yield conv(f"{n}_branch2a", x, blk.branch2a)
        yield relu(f"{n}_branch2a_relu", f"{n}_branch2a")
        yield conv(f"{n}_branch2b", f"{n}_branch2a", blk.branch2b)
        yield (n, "Eltwise", [short, f"{n}_branch2b"], n, ("eltwise_param", dict(operation="SUM")), [])
        yield relu(f"{n}_relu", n)
        x = n
    yield ("pool5", "Pooling", [x], "pool5", ("pooling_param", dict(pool="AVE", kernel_size=7, stride=1)), [])
    fc = model.fc1000
    yield ("fc1000", "InnerProduct", ["pool5"], "fc1000",
           ("inner_product_param", dict(num_output=fc.out_features)),
           [fc.weight.detach().numpy(), fc.bias.detach().numpy()])
    yield ("prob", "Softmax", ["fc1000"], "prob", None, [])


INPUT_LAYER = """layer {
  name: "data"
  type: "Input"
  top: "data"
  input_param {
    shape {
      dim: 1
      dim: 3
      dim: 224
      dim: 224
    }
  }
}
"""

# Tutorial step (1): quantization reads calibration images through an ImageData layer.
CALIB_LAYER = """layer {
  name: "data"
  type: "ImageData"
  top: "data"
  top: "label"
  include {
    phase: TRAIN
  }
  transform_param {
    mirror: false
  }
  image_data_param {
    source: "dataset/calibration.txt"
    root_folder: "dataset/"
    batch_size: 16
  }
}
"""


def prototxt(layers, first):
    out = [f'name: "{NET}"\n', first]
    for name, ltype, bottoms, top, params, _ in layers:
        s = f'layer {{\n  name: "{name}"\n  type: "{ltype}"\n'
        s += "".join(f'  bottom: "{b}"\n' for b in bottoms) + f'  top: "{top}"\n'
        if params:
            key, kv = params
            s += f"  {key} {{\n" + "".join(f"    {k}: {v}\n" for k, v in kv.items()) + "  }\n"
        out.append(s + "}\n")
    return "".join(out)


# ----------------------------------------------------------------------------- package
FIX_DEPLOY = r'''"""Tutorial step before vai_c_caffe: deploy.prototxt must start with exactly one plain
Input layer (1x3x224x224) - drop transform_param / phase / extra data layers the quantizer emits."""
import re, sys
p = sys.argv[1]
s = open(p).read()
blocks = re.findall(r"layer\s*\{.*?\n\}\n?", s, re.S)
head = s[:s.index(blocks[0])] if blocks else s
keep = [b for b in blocks if not re.search(r'name:\s*"data"', b)]
data = """layer {
  name: "data"
  type: "Input"
  top: "data"
  input_param {
    shape {
      dim: 1
      dim: 3
      dim: 224
      dim: 224
    }
  }
}
"""
open(p, "w").write(head + data + "".join(keep))
print("fixed", p, "-", len(blocks) - len(keep), "data layer(s) replaced")
'''

RUN_SH = r'''#!/bin/bash
# Run INSIDE the Vitis-AI 1.2.1 docker (tutorial section 3.2 3) "Quantization & Compile"):
#   cd /opt/vitis_ai_1.2.1 && ./docker_run.sh xilinx/vitis-ai-cpu:1.2.1
#   cd /workspace/rps_resnet18 && bash run_vitis_ai.sh
# Output: compile/dpu_rps_resnet18_0.elf  -> copy to project_rps/libs/inference/model/
set -e
cd "$(dirname "$0")"
source /opt/vitis_ai/conda/etc/profile.d/conda.sh 2>/dev/null || true
conda activate vitis-ai-caffe

vai_q_caffe quantize -model float/quant.prototxt -weights float/rps_resnet18.caffemodel \
    -method 1 -output_dir quantize/ -calib_iter 10

python fix_deploy.py quantize/deploy.prototxt

vai_c_caffe --prototxt quantize/deploy.prototxt --caffemodel quantize/deploy.caffemodel \
    --output_dir compile/ --net_name rps_resnet18 --arch common/arch.json

ls -l compile/
echo "OK -> compile/dpu_rps_resnet18_0.elf"
'''


def calibration_set(n=200):
    """Board-like inputs for quantizer calibration (gray x3 224x224), written to dataset/."""
    from train import RPSData, cgi_items, webcam_items
    items = cgi_items("train") + webcam_items()
    random.Random(1).shuffle(items)
    ds = RPSData(items[:n], train=False, none_count=n // 4, seed=123)
    out = os.path.join(PKG, "dataset", "images")
    os.makedirs(out, exist_ok=True)
    lines = []
    for i in range(len(ds)):
        x, y = ds[i]
        fn = f"{i:04d}.jpg"
        cv2.imwrite(os.path.join(out, fn), x.numpy().transpose(1, 2, 0).astype(np.uint8))
        lines.append(f"images/{fn} {y}\n")
    open(os.path.join(PKG, "dataset", "calibration.txt"), "w", newline="\n").writelines(lines)
    return len(lines)


def verify(model, proto, weights):
    """Same input through PyTorch and through the exported Caffe files (OpenCV DNN)."""
    from train import RPSData, cgi_items, webcam_items
    net = cv2.dnn.readNetFromCaffe(proto, weights)
    ds = RPSData(cgi_items("test") + webcam_items()[:100], train=False, none_count=100, seed=7)
    idx = random.Random(0).sample(range(len(ds)), min(300, len(ds)))
    max_diff, agree, correct = 0.0, 0, 0
    model.eval()
    with torch.no_grad():
        for i in idx:
            x, y = ds[i]
            pt = torch.softmax(model(x[None]), 1)[0].numpy()
            net.setInput(x[None].numpy())
            cf = net.forward().flatten()
            max_diff = max(max_diff, float(np.abs(pt - cf).max()))
            agree += pt.argmax() == cf.argmax()
            correct += cf.argmax() == y
    print(f"verify: {len(idx)} images  max |prob diff| {max_diff:.2e}  "
          f"top1 agree {agree}/{len(idx)}  caffe acc {correct / len(idx):.3f}")
    return max_diff < 1e-3 and agree == len(idx)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ckpt", default=os.path.join(RUNS, "best.pt"))
    args = ap.parse_args()

    model = CaffeResNet18(len(CLASSES))
    model.load_state_dict(torch.load(args.ckpt, map_location="cpu", weights_only=True))
    model.eval()
    layers = list(graph(model))

    for d in ("float", "common", "dataset", "quantize", "compile"):
        os.makedirs(os.path.join(PKG, d), exist_ok=True)
    proto = os.path.join(PKG, "float", "test.prototxt")
    weights = os.path.join(PKG, "float", f"{NET}.caffemodel")
    open(proto, "w", newline="\n").write(prototxt(layers, INPUT_LAYER))
    open(os.path.join(PKG, "float", "quant.prototxt"), "w", newline="\n").write(prototxt(layers, CALIB_LAYER))
    with open(weights, "wb") as f:
        f.write(_ld(1, NET.encode()) + b"".join(_layer(n, t, bl) for n, t, _, _, _, bl in layers if bl))

    src = os.path.join(KIT, "mnist_resnet18", "common")
    for fn in ("arch.json", "fmc_dpu.dcf"):                 # same DPU as the MNIST example
        shutil.copy(os.path.join(src, fn), os.path.join(PKG, "common", fn))
    open(os.path.join(PKG, "words.txt"), "w", newline="\n").write("\n".join(CLASSES) + "\n")
    open(os.path.join(PKG, "fix_deploy.py"), "w", newline="\n").write(FIX_DEPLOY)
    open(os.path.join(PKG, "run_vitis_ai.sh"), "w", newline="\n").write(RUN_SH)
    n = calibration_set()

    print(f"package: {PKG}")
    print(f"  float/test.prototxt, float/quant.prototxt, float/{NET}.caffemodel "
          f"({os.path.getsize(weights) / 1e6:.1f} MB), {n} calibration images")
    ok = verify(model, proto, weights)
    print("export OK" if ok else "EXPORT MISMATCH")
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
