"""
Tiny CNN for the Rock-Paper-Scissors accelerator (replaces ResNet18 so everything fits in
XC7Z020 on-chip BRAM) + INT8 quantization + bit-exact integer golden model + RTL test vectors.

Network (input 1x32x32 uint8 gray = ROI 224x224 -> gray -> resize INTER_AREA):
    conv1 3x3 pad1  1-> 8  32x32  ReLU  maxpool2 -> 8x16x16
    conv2 3x3 pad1  8->16  16x16  ReLU  maxpool2 -> 16x8x8
    conv3 3x3 pad1 16->16   8x8   ReLU  maxpool2 -> 16x4x4
    fc    256 -> 4  (flatten order c, y, x)          -> int32 logits, argmax = class

Integer arithmetic (the spec the RTL must match, see golden_forward):
    acc  = sum(w_int8 * a_uint8) + bias_int32                    (signed, fits 25 bits)
    y    = (acc * M + (1 << (S - 1))) >> S                       (M < 2^16, arithmetic shift)
    a'   = clamp(y, 0, 255)                                      (ReLU + saturation)
    pool = max over 2x2
    fc   = sum(w_int8 * a_uint8) + bias_int32  -> logits (no requant), class = first argmax

  python tiny_cnn.py train      # float training (short), runs/tiny_float.pt
  python tiny_cnn.py quant      # fold BN, calibrate, quantize -> runs/tiny_int8.npz, accuracy report
  python tiny_cnn.py export     # weights/params/test vectors for RTL -> hw/export/
  python tiny_cnn.py all
"""
import argparse
import json
import os
import random
import sys
import time

import cv2
import numpy as np
import torch
import torch.nn as nn
import torch.nn.functional as F

HW = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HW), "rps"))
from common import CLASSES                                             # noqa: E402
from train import RPSData, cgi_items, split_webcam, webcam_items       # noqa: E402

RUNS = os.path.join(HW, "runs")
EXPORT = os.path.join(HW, "export")
IN = 32
CH = [1, 8, 16, 16]                     # conv channels
FC_IN = CH[-1] * (IN // 8) ** 2         # 16 * 4 * 4 = 256
M_BITS = 16                             # requant multiplier width (unsigned)


# ----------------------------------------------------------------------------- data
def to_tiny(x224):
    """RPSData sample (3x224x224 float 0..255, gray replicated) -> 32x32 uint8, as the ARM
    will do on the board: cv2.resize(gray_roi, (32, 32), INTER_AREA)."""
    g = x224[0].numpy().astype(np.uint8)
    return cv2.resize(g, (IN, IN), interpolation=cv2.INTER_AREA)


class Tiny(torch.utils.data.Dataset):
    def __init__(self, base):
        self.base = base

    def __len__(self):
        return len(self.base)

    def __getitem__(self, i):
        x, y = self.base[i]
        return torch.from_numpy(to_tiny(x)[None].astype(np.float32) / 255.0), y


def datasets():
    web_train, web_val = split_webcam(webcam_items())
    cgi = cgi_items("train")
    rep = max(1, round(len(cgi) / max(len(web_train), 1)))
    train = RPSData(cgi + web_train * rep, True, none_count=(len(cgi) + len(web_train) * rep) // 4)
    return Tiny(train), Tiny(RPSData(web_val, False, none_count=0)), \
        Tiny(RPSData(cgi_items("test"), False, none_count=124))


# ----------------------------------------------------------------------------- float model
class TinyCNN(nn.Module):
    def __init__(self):
        super().__init__()
        self.convs = nn.ModuleList(nn.Conv2d(CH[i], CH[i + 1], 3, 1, 1, bias=False) for i in range(3))
        self.bns = nn.ModuleList(nn.BatchNorm2d(CH[i + 1]) for i in range(3))
        self.fc = nn.Linear(FC_IN, len(CLASSES))

    def forward(self, x):                       # x: N,1,32,32 in [0,1]
        for c, b in zip(self.convs, self.bns):
            x = F.max_pool2d(F.relu(b(c(x))), 2)
        return self.fc(torch.flatten(x, 1))


def accuracy(fn, ds):
    ok = conf = 0
    conf = np.zeros((len(CLASSES),) * 2, int)
    for i in range(len(ds)):
        x, y = ds[i]
        p = fn(x)
        conf[y, p] += 1
    return conf.trace() / max(conf.sum(), 1), conf


def train(args):
    torch.manual_seed(0); random.seed(0)
    tr, wv, cv = datasets()
    dl = torch.utils.data.DataLoader(tr, 64, shuffle=True, num_workers=args.workers,
                                     persistent_workers=True, drop_last=True)
    m = TinyCNN()
    opt = torch.optim.AdamW(m.parameters(), 3e-3, weight_decay=1e-4)
    sched = torch.optim.lr_scheduler.OneCycleLR(opt, 3e-3, total_steps=args.epochs * len(dl))
    os.makedirs(RUNS, exist_ok=True)
    print(f"train {len(tr)}  val webcam {len(wv)}  val cgi {len(cv)}  params "
          f"{sum(p.numel() for p in m.parameters())}")
    best = -1
    for ep in range(args.epochs):
        m.train(); t0 = time.time()
        for x, y in dl:
            loss = F.cross_entropy(m(x), y, label_smoothing=0.05)
            opt.zero_grad(); loss.backward(); opt.step(); sched.step()
        m.eval()
        with torch.no_grad():
            f = lambda x: int(m(x[None]).argmax())
            aw, _ = accuracy(f, wv); ac, _ = accuracy(f, cv)
        print(f"epoch {ep + 1}: loss {loss.item():.3f}  val webcam {aw:.3f}  val cgi {ac:.3f}  "
              f"({time.time() - t0:.0f}s)", flush=True)
        if aw >= best:
            best = aw
            torch.save(m.state_dict(), os.path.join(RUNS, "tiny_float.pt"))
    print("best webcam", best)


# ----------------------------------------------------------------------------- quantization
def fold_bn(conv, bn):
    s = bn.weight / torch.sqrt(bn.running_var + bn.eps)
    return (conv.weight * s.view(-1, 1, 1, 1)).detach().numpy(), \
        (bn.bias - bn.running_mean * s).detach().numpy()


def float_forward(layers, x):
    """BN-folded float network, returns post-pool activations of each layer + logits."""
    acts = []
    for w, b in layers["conv"]:
        x = F.conv2d(x, torch.from_numpy(w), torch.from_numpy(b), padding=1)
        x = F.max_pool2d(F.relu(x), 2)
        acts.append(x)
    wf, bf = layers["fc"]
    return acts, torch.flatten(x, 1) @ torch.from_numpy(wf).T + torch.from_numpy(bf)


def requant_params(real):
    """real multiplier -> (M, S) with M < 2^M_BITS, as large as possible for precision."""
    S = 0
    while real * (1 << (S + 1)) < (1 << M_BITS) - 1 and S < 62:
        S += 1
    return int(round(real * (1 << S))), S


def quant(args):
    m = TinyCNN(); m.load_state_dict(torch.load(os.path.join(RUNS, "tiny_float.pt"), weights_only=True)); m.eval()
    layers = {"conv": [fold_bn(c, b) for c, b in zip(m.convs, m.bns)],
              "fc": (m.fc.weight.detach().numpy(), m.fc.bias.detach().numpy())}

    # activation scales from calibration images (99.99th percentile of post-ReLU values)
    tr, wv, cv = datasets()
    calib = torch.stack([tr[i][0] for i in random.Random(0).sample(range(len(tr)), 300)])
    with torch.no_grad():
        acts, _ = float_forward(layers, calib)
    s_act = [1.0 / 255] + [float(np.percentile(a.numpy(), 99.99)) / 255 for a in acts]

    q = {}
    for i, (w, b) in enumerate(layers["conv"]):
        s_w = np.abs(w).max() / 127
        q[f"w{i + 1}"] = np.clip(np.round(w / s_w), -127, 127).astype(np.int8)
        q[f"b{i + 1}"] = np.round(b / (s_act[i] * s_w)).astype(np.int32)
        M, S = requant_params(s_act[i] * s_w / s_act[i + 1])
        q[f"M{i + 1}"], q[f"S{i + 1}"] = np.int64(M), np.int64(S)
    wf, bf = layers["fc"]
    s_w = np.abs(wf).max() / 127
    q["wfc"] = np.clip(np.round(wf / s_w), -127, 127).astype(np.int8)
    q["bfc"] = np.round(bf / (s_act[3] * s_w)).astype(np.int32)
    np.savez(os.path.join(RUNS, "tiny_int8.npz"), **q)

    print("requant (M, S):", [(int(q[f'M{i}']), int(q[f'S{i}'])) for i in (1, 2, 3)])
    f_float = lambda x: int(float_forward(layers, x[None])[1].argmax())
    f_int = lambda x: golden_forward(q, (x[0].numpy() * 255).round().astype(np.uint8))["cls"]
    with torch.no_grad():
        for name, ds in (("webcam held-out", wv), ("cgi test", cv)):
            af, _ = accuracy(f_float, ds)
            ai, conf = accuracy(f_int, ds)
            print(f"{name:16s} float {af:.3f}   int8 golden {ai:.3f}")
    print("int8 confusion on webcam (rows=true " + "/".join(CLASSES) + ")\n", accuracy(f_int, wv)[1])


# ----------------------------------------------------------------------------- golden model
def requant(acc, M, S):
    y = (acc.astype(np.int64) * int(M) + (1 << (int(S) - 1))) >> int(S)
    return np.clip(y, 0, 255).astype(np.uint8)


def conv3x3(a, w, b):
    """a: C,H,W uint8   w: K,C,3,3 int8   b: K int32  ->  K,H,W int32 (zero padding 1)"""
    C, H, W = a.shape
    p = np.zeros((C, H + 2, W + 2), np.int64)
    p[:, 1:-1, 1:-1] = a
    acc = np.zeros((w.shape[0], H, W), np.int64)
    for ky in range(3):
        for kx in range(3):
            acc += np.einsum("kc,chw->khw", w[:, :, ky, kx].astype(np.int64), p[:, ky:ky + H, kx:kx + W])
    acc += b.astype(np.int64)[:, None, None]
    assert np.abs(acc).max() < (1 << 24), "accumulator exceeds 25-bit signed"
    return acc.astype(np.int32)


def maxpool2(a):
    C, H, W = a.shape
    return a.reshape(C, H // 2, 2, W // 2, 2).max(axis=(2, 4))


def golden_forward(q, img):
    """img: 32x32 uint8. Returns every intermediate tensor (for RTL test vectors)."""
    t = {"in": img[None].astype(np.uint8)}
    a = t["in"]
    for i in (1, 2, 3):
        acc = conv3x3(a, q[f"w{i}"], q[f"b{i}"])
        r = requant(acc, q[f"M{i}"], q[f"S{i}"])
        a = maxpool2(r)
        t[f"acc{i}"], t[f"relu{i}"], t[f"pool{i}"] = acc, r, a
    logits = q["wfc"].astype(np.int64) @ a.reshape(-1).astype(np.int64) + q["bfc"].astype(np.int64)
    t["logits"] = logits.astype(np.int32)
    t["cls"] = int(np.argmax(logits))
    return t


# ----------------------------------------------------------------------------- export for RTL
LANES = 8
# Layer table shared by the architecture model (arch_model.py) and the RTL config ROM.
#   C, K = in/out channels, H = W = input size, src/dst = feature buffer, wbase/bbase = ROM bases
LAYERS = [dict(name="L1", C=1, K=8, H=32, src="A", dst="B", wbase=0, bbase=0, q=1),
          dict(name="L2", C=8, K=16, H=16, src="B", dst="A", wbase=9, bbase=8, q=2),
          dict(name="L3", C=16, K=16, H=8, src="A", dst="B", wbase=153, bbase=24, q=3)]
FC = dict(src="B", wbase=441, bbase=40, n=FC_IN)
ROM_WORDS = 441 + FC_IN                 # 697


def pack_weight_rom(q):
    """64-bit words, word[lane] = int8 weight of output channel og*8+lane.
    conv word index = wbase + (og*C + ic)*9 + ky*3 + kx ; FC word index = wbase + i (lanes 0..3)."""
    rom = np.zeros((ROM_WORDS, LANES), np.int8)
    for L in LAYERS:
        w = q[f"w{L['q']}"]
        for og in range(L["K"] // LANES):
            for ic in range(L["C"]):
                for k in range(9):
                    rom[L["wbase"] + (og * L["C"] + ic) * 9 + k] = w[og * LANES:(og + 1) * LANES, ic, k // 3, k % 3]
    rom[FC["wbase"]:FC["wbase"] + FC["n"], :len(CLASSES)] = q["wfc"].T
    return rom


def memh(path, arr, bits):
    """One value per line, two's complement hex, flattened in C order ($readmemh)."""
    v = np.asarray(arr).reshape(-1).astype(np.int64) & ((1 << bits) - 1)
    w = (bits + 3) // 4
    with open(path, "w", newline="\n") as f:
        f.writelines(f"{x:0{w}x}\n" for x in v)


def export(args):
    q = dict(np.load(os.path.join(RUNS, "tiny_int8.npz")))
    os.makedirs(os.path.join(EXPORT, "vectors"), exist_ok=True)
    for i in (1, 2, 3):
        memh(os.path.join(EXPORT, f"w{i}.mem"), q[f"w{i}"], 8)        # order [oc][ic][ky][kx]
        memh(os.path.join(EXPORT, f"b{i}.mem"), q[f"b{i}"], 32)
    memh(os.path.join(EXPORT, "wfc.mem"), q["wfc"], 8)                # order [class][c*16+y*4+x]
    memh(os.path.join(EXPORT, "bfc.mem"), q["bfc"], 32)

    # ROM images in the accelerator's layout (ARCHITECTURE.md section 4)
    words = pack_weight_rom(q)
    with open(os.path.join(EXPORT, "wrom.mem"), "w", newline="\n") as f:
        f.writelines("".join(f"{int(v) & 0xFF:02x}" for v in w[::-1]) + "\n" for w in words)  # lane7..lane0
    memh(os.path.join(EXPORT, "brom.mem"), np.concatenate([q["b1"], q["b2"], q["b3"], q["bfc"]]), 32)

    with open(os.path.join(EXPORT, "tiny_cnn_params.vh"), "w", newline="\n") as f:
        f.write("// generated by hw/tiny_cnn.py export - requant y = (acc*M + 2^(S-1)) >>> S\n")
        for i in (1, 2, 3):
            f.write(f"localparam integer L{i}_M = {int(q[f'M{i}'])};\nlocalparam integer L{i}_S = {int(q[f'S{i}'])};\n")
        f.write(f"localparam integer IN_W = {IN};\nlocalparam integer N_CLASS = {len(CLASSES)};\n")
        f.write("localparam integer CH0 = %d, CH1 = %d, CH2 = %d, CH3 = %d;\n" % tuple(CH))

    # test vectors: real held-out webcam photos + CGI test + none
    tr, wv, cv = datasets()
    pick = [(wv, i) for i in random.Random(1).sample(range(len(wv)), min(12, len(wv)))] + \
           [(cv, i) for i in random.Random(2).sample(range(len(cv)), 8)]
    index = []
    for n, (ds, i) in enumerate(pick):
        x, y = ds[i]
        img = (x[0].numpy() * 255).round().astype(np.uint8)
        t = golden_forward(q, img)
        d = os.path.join(EXPORT, "vectors", f"img{n:02d}")
        os.makedirs(d, exist_ok=True)
        memh(os.path.join(d, "in.mem"), t["in"], 8)
        for k in (1, 2, 3):
            memh(os.path.join(d, f"acc{k}.mem"), t[f"acc{k}"], 32)
            memh(os.path.join(d, f"relu{k}.mem"), t[f"relu{k}"], 8)
            memh(os.path.join(d, f"pool{k}.mem"), t[f"pool{k}"], 8)
        memh(os.path.join(d, "logits.mem"), t["logits"], 32)
        cv2.imwrite(os.path.join(d, "in.png"), cv2.resize(img, (128, 128), interpolation=cv2.INTER_NEAREST))
        index.append({"name": f"img{n:02d}", "label": CLASSES[y], "golden": CLASSES[t["cls"]],
                      "logits": [int(v) for v in t["logits"]]})
    json.dump(index, open(os.path.join(EXPORT, "vectors", "index.json"), "w"), indent=1)

    # memory / compute budget
    wbytes = sum(q[k].size for k in ("w1", "w2", "w3", "wfc"))
    bbytes = 4 * sum(q[k].size for k in ("b1", "b2", "b3", "bfc"))
    fmap = {"in": IN * IN, "relu1": 8 * 32 * 32, "pool1": 8 * 16 * 16, "pool2": 16 * 8 * 8, "pool3": 16 * 4 * 4}
    macs = 32 * 32 * 9 * 1 * 8 + 16 * 16 * 9 * 8 * 16 + 8 * 8 * 9 * 16 * 16 + FC_IN * len(CLASSES)
    maxacc = max(int(np.abs(golden_forward(q, (ds[i][0][0].numpy() * 255).astype(np.uint8))[f"acc{k}"]).max())
                 for ds, i in pick for k in (1, 2, 3))
    budget = {"weights_bytes": int(wbytes), "bias_bytes": int(bbytes), "feature_map_bytes": fmap,
              "macs_per_frame": macs, "max_abs_acc_in_vectors": maxacc,
              "cycles_per_frame_at_1_mac": macs, "ms_per_frame_1mac_100MHz": macs / 1e5}
    json.dump(budget, open(os.path.join(EXPORT, "budget.json"), "w"), indent=1)
    print(json.dumps(budget, indent=1))
    ok = sum(e["label"] == e["golden"] for e in index)
    print(f"exported {len(index)} test vectors ({ok} golden-correct) -> {EXPORT}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["train", "quant", "export", "all"])
    ap.add_argument("--epochs", type=int, default=6)
    ap.add_argument("--workers", type=int, default=6)
    args = ap.parse_args()
    for c in (["train", "quant", "export"] if args.cmd == "all" else [args.cmd]):
        {"train": train, "quant": quant, "export": export}[c](args)


if __name__ == "__main__":
    main()
