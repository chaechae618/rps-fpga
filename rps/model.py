"""
PyTorch copy of mnist_resnet18/float/test.prototxt (Caffe ResNet18 used by the kit), layer for
layer, so the trained weights can be written back into a Caffe model the DPU toolchain accepts.

Differences from torchvision.resnet18 that matter for the export:
  * pool1 is Caffe-style: 3x3/2, no padding, ceil mode (same 56x56 output, different alignment)
  * res2a has a 1x1 projection shortcut (res2a_branch1) - torchvision's first block has none
  * input is raw BGR 0..255 with no mean/scale (like the kit's MNIST model, kernel mean 0,0,0)
"""
import torch
import torch.nn as nn
import torch.nn.functional as F


class ConvBN(nn.Module):
    def __init__(self, cin, cout, k, s, p):
        super().__init__()
        self.conv = nn.Conv2d(cin, cout, k, s, p, bias=False)
        self.bn = nn.BatchNorm2d(cout)

    def forward(self, x):
        return self.bn(self.conv(x))


class Block(nn.Module):
    def __init__(self, name, cin, cout, stride, project):
        super().__init__()
        self.name = name                                   # e.g. "res3a"
        self.branch1 = ConvBN(cin, cout, 1, stride, 0) if project else None
        self.branch2a = ConvBN(cin, cout, 3, stride, 1)
        self.branch2b = ConvBN(cout, cout, 3, 1, 1)

    def forward(self, x):
        short = self.branch1(x) if self.branch1 is not None else x
        y = F.relu(self.branch2a(x))
        return F.relu(short + self.branch2b(y))


class CaffeResNet18(nn.Module):
    def __init__(self, num_classes):
        super().__init__()
        self.conv1 = ConvBN(3, 64, 7, 2, 3)
        cfg = [("res2a", 64, 64, 1, True), ("res2b", 64, 64, 1, False),
               ("res3a", 64, 128, 2, True), ("res3b", 128, 128, 1, False),
               ("res4a", 128, 256, 2, True), ("res4b", 256, 256, 1, False),
               ("res5a", 256, 512, 2, True), ("res5b", 512, 512, 1, False)]
        self.blocks = nn.ModuleList(Block(*c) for c in cfg)
        self.fc1000 = nn.Linear(512, num_classes)

    def forward(self, x):                                   # x: N,3,224,224 BGR 0..255
        x = F.relu(self.conv1(x))
        x = F.max_pool2d(x, 3, 2, 0, ceil_mode=True)        # pool1
        for b in self.blocks:
            x = b(x)
        x = F.avg_pool2d(x, 7, 1)                           # pool5
        return self.fc1000(torch.flatten(x, 1))             # logits; "prob" softmax is separate


# ImageNet normalisation torchvision weights expect (RGB order, 0..1 input).
_MEAN = torch.tensor([0.485, 0.456, 0.406])
_STD = torch.tensor([0.229, 0.224, 0.225])


def load_imagenet(model, path):
    """Initialise from torchvision resnet18 weights.
    conv1 is rewritten so the network takes raw BGR 0..255 directly:
        conv(norm(x)) = conv'(x) + const,  conv'[:, c_bgr] = conv[:, c_rgb] / (255 * std)
    The constant offset is moved into bn_conv1's running mean (exact except at the zero-padded
    border); pool1's Caffe alignment differs slightly, which fine-tuning absorbs."""
    sd = torch.load(path, map_location="cpu", weights_only=True)
    m = {}

    def cbn(dst, conv, bn):
        m[f"{dst}.conv.weight"] = sd[f"{conv}.weight"]
        for k in ("weight", "bias", "running_mean", "running_var"):
            m[f"{dst}.bn.{k}"] = sd[f"{bn}.{k}"]

    cbn("conv1", "conv1", "bn1")
    w0 = sd["conv1.weight"]
    w = w0 / (255.0 * _STD.view(1, 3, 1, 1))
    m["conv1.conv.weight"] = w.flip(1)                        # RGB -> BGR input channels
    # conv'(x) = conv(norm(x)) + sum(W * mean / std): shift bn_conv1's mean by that constant
    m["conv1.bn.running_mean"] = sd["bn1.running_mean"] + (w0 * (_MEAN / _STD).view(1, 3, 1, 1)).sum((1, 2, 3))
    for i, (layer, blk) in enumerate([(l, b) for l in range(1, 5) for b in range(2)]):
        tv = f"layer{layer}.{blk}"
        cbn(f"blocks.{i}.branch2a", f"{tv}.conv1", f"{tv}.bn1")
        cbn(f"blocks.{i}.branch2b", f"{tv}.conv2", f"{tv}.bn2")
        if f"{tv}.downsample.0.weight" in sd:
            cbn(f"blocks.{i}.branch1", f"{tv}.downsample.0", f"{tv}.downsample.1")
    missing, unexpected = model.load_state_dict(m, strict=False)

    # res2a_branch1 does not exist in torchvision: start it as an identity shortcut.
    b = model.blocks[0].branch1
    with torch.no_grad():
        b.conv.weight.zero_()
        b.conv.weight[:, :, 0, 0] = torch.eye(64)
        b.bn.weight.fill_(1.0); b.bn.bias.zero_()
        b.bn.running_mean.zero_(); b.bn.running_var.fill_(1.0 - b.bn.eps)
    left = [k for k in missing if not k.startswith(("fc1000", "blocks.0.branch1"))
            and not k.endswith("num_batches_tracked")]
    assert not left and not unexpected, (left, unexpected)
    return model
