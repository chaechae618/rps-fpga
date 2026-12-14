"""
Train the Rock-Paper-Scissors classifier (Caffe-compatible ResNet18) on the PC CPU.

Data (see common.CLASSES):
  data/cgi/train|test   TensorFlow rps dataset: CGI hands on white background
  data/webcam/<class>/  your own ROI crops from capture.py (real camera, real background)
  data/background/      full camera frames without hands (capture.py, key b)

Why compositing: the MNIST example failed on the webcam because every training image looked the
same (clean, centred, white). Here every CGI hand is cut out and pasted at a random size,
position and angle onto random camera backgrounds / textures, under random lighting, so the
model never sees "studio" images only. The same input path as the board is used at the end
(gray -> 3 channels, raw 0..255).

  python train.py --epochs 8
"""
import argparse
import glob
import os
import random
import time

import cv2
import numpy as np
import torch
import torch.nn.functional as F
from torch.utils.data import DataLoader, Dataset

from common import CLASSES, DATA, DOWNLOADS, INPUT, KIT, RUNS, to_net_input
from model import CaffeResNet18, load_imagenet

NONE = CLASSES.index("none")


# ----------------------------------------------------------------------------- sources
def cgi_items(split):
    root = os.path.join(DATA, "cgi", split)
    return [(p, CLASSES.index(c)) for c in CLASSES[:3]
            for p in glob.glob(os.path.join(root, "*", c, "*.png"))]


def webcam_items():
    return [(p, CLASSES.index(c)) for c in CLASSES
            for p in sorted(glob.glob(os.path.join(DATA, "webcam", c, "*.jpg")))]


def split_webcam(items, chunk=16, every=5):
    """Neighbouring frames are near-duplicates, so a random split would leak. Cut each class's
    recording (sorted by timestamp) into chunks of `chunk` frames and hold out every
    `every`-th chunk for validation."""
    train, val = [], []
    for c in range(len(CLASSES)):
        seq = [it for it in items if it[1] == c]
        for i, it in enumerate(seq):
            (val if (i // chunk) % every == every - 1 else train).append(it)
    return train, val


def background_paths():
    """Real frames (data/background) + any other photos in the kit that contain no hands
    (MNIST paper digits) - both make good 'none' examples and paste targets."""
    own = glob.glob(os.path.join(DATA, "background", "*.jpg"))
    digits = glob.glob(os.path.join(KIT, "mnist_resnet18", "dataset", "*", "*", "test", "*.jpg"))
    random.Random(0).shuffle(digits)
    return own, digits[:400]


def hand_mask(rgba):
    """CGI background is neutral white/grey with soft shadows. Skin (light or dark) is either
    reddish (R > B), darker than the background, or saturated (nail polish)."""
    bgr = rgba[..., :3]
    b, r = bgr[..., 0].astype(int), bgr[..., 2].astype(int)
    lo, hi = bgr.min(2).astype(int), bgr.max(2).astype(int)
    m = (((r - b) > 10) | (lo < 150) | ((hi - lo) > 30)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, lab, stats, _ = cv2.connectedComponentsWithStats(m)
    if n > 1:
        m = (lab == 1 + np.argmax(stats[1:, cv2.CC_STAT_AREA])).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
    return cv2.GaussianBlur(m.astype(np.float32), (3, 3), 0)


# ----------------------------------------------------------------------------- augmentation
def synthetic_bg(rng):
    kind = rng.randint(4)
    if kind == 0:   # flat wall / desk
        img = np.full((INPUT, INPUT, 3), rng.randint(20, 240, 3), np.uint8)
    elif kind == 1:  # light gradient
        a, b = rng.randint(0, 255, 3), rng.randint(0, 255, 3)
        t = np.linspace(0, 1, INPUT)[:, None, None]
        img = (a * (1 - t) + b * t).repeat(INPUT, 1).astype(np.uint8)
    elif kind == 2:  # noise texture
        img = cv2.GaussianBlur(rng.randint(0, 255, (INPUT, INPUT, 3)).astype(np.uint8), (0, 0), rng.uniform(1, 8))
    else:            # random shapes / clutter
        img = np.full((INPUT, INPUT, 3), rng.randint(0, 255, 3), np.uint8)
        for _ in range(rng.randint(3, 12)):
            c = tuple(int(v) for v in rng.randint(0, 255, 3))
            p1, p2 = tuple(rng.randint(-50, 274, 2)), tuple(rng.randint(-50, 274, 2))
            if rng.rand() < .5:
                cv2.rectangle(img, p1, p2, c, -1 if rng.rand() < .5 else int(rng.randint(1, 20)))
            else:
                cv2.line(img, p1, p2, c, int(rng.randint(1, 20)))
    return img


def random_crop(img, rng):
    h, w = img.shape[:2]
    s = int(min(h, w) * rng.uniform(0.35, 1.0))
    y, x = rng.randint(0, h - s + 1), rng.randint(0, w - s + 1)
    return cv2.resize(img[y:y + s, x:x + s], (INPUT, INPUT))


def photometric(img, rng):
    img = img.astype(np.float32)
    img = img * rng.uniform(0.55, 1.35) + rng.uniform(-45, 45)          # exposure
    img = 255 * (np.clip(img, 0, 255) / 255) ** rng.uniform(0.7, 1.5)   # gamma
    if rng.rand() < 0.4:                                                 # uneven light
        g = np.linspace(rng.uniform(.55, 1), rng.uniform(.55, 1), INPUT)
        img *= (g[None, :, None] if rng.rand() < .5 else g[:, None, None])
    if rng.rand() < 0.3:
        img = cv2.GaussianBlur(img, (0, 0), rng.uniform(0.5, 2.0))
    if rng.rand() < 0.5:
        img += rng.normal(0, rng.uniform(2, 12), img.shape)
    return np.clip(img, 0, 255).astype(np.uint8)


def geometric(img, rng, mask=None, scale=(0.75, 1.15)):
    s = rng.uniform(*scale)
    M = cv2.getRotationMatrix2D((INPUT / 2, INPUT / 2), rng.uniform(-35, 35), s)
    M[:, 2] += rng.uniform(-0.18, 0.18, 2) * INPUT
    out = cv2.warpAffine(img, M, (INPUT, INPUT), borderMode=cv2.BORDER_REFLECT)
    if mask is not None:
        mask = cv2.warpAffine(mask, M, (INPUT, INPUT), borderValue=0)
    if rng.rand() < 0.5:
        out = out[:, ::-1]
        mask = None if mask is None else mask[:, ::-1]
    return out, mask


class RPSData(Dataset):
    def __init__(self, items, train, none_count, seed=0):
        self.items, self.train, self.seed = items, train, seed
        self.bg_own, self.bg_digits = background_paths()
        self.none_count = none_count
        self.cache = {}

    def __len__(self):
        return len(self.items) + self.none_count

    def _read(self, p):
        if p not in self.cache:
            img = cv2.imread(p, cv2.IMREAD_UNCHANGED)
            if img.ndim == 2:
                img = cv2.cvtColor(img, cv2.COLOR_GRAY2BGR)
            self.cache[p] = img
        return self.cache[p]

    def background(self, rng):
        r = rng.rand()
        if self.bg_own and r < 0.5:
            return random_crop(self._read(self.bg_own[rng.randint(len(self.bg_own))]), rng)
        if r < 0.6:
            return random_crop(self._read(self.bg_digits[rng.randint(len(self.bg_digits))]), rng)
        return synthetic_bg(rng)

    def __getitem__(self, i):
        rng = np.random.RandomState(None if self.train else self.seed + i)
        if i >= len(self.items):                                   # synthetic "none"
            img, label = self.background(rng), NONE
        else:
            p, label = self.items[i]
            src = self._read(p)
            if src.shape[2] == 4:                                  # CGI: cut out + paste
                hand = cv2.resize(src, (INPUT, INPUT), interpolation=cv2.INTER_AREA)
                mask = hand_mask(hand)
                hand, mask = geometric(hand[..., :3], rng, mask)
                bg = self.background(rng).astype(np.float32)
                a = mask[..., None]
                img = (hand * a + bg * (1 - a)).astype(np.uint8)
            else:                                                  # real webcam crop
                img = cv2.resize(src, (INPUT, INPUT))
                if self.train:
                    img, _ = geometric(img, rng, scale=(0.9, 1.1))
        if self.train or i >= len(self.items) or self.items[i][0].endswith(".png"):
            img = photometric(img, rng)
        x = to_net_input(np.ascontiguousarray(img))                # board path: gray x3, 0..255
        return torch.from_numpy(x.transpose(2, 0, 1).astype(np.float32)), label


# ----------------------------------------------------------------------------- training
def evaluate(model, loader):
    model.eval()
    conf = np.zeros((len(CLASSES),) * 2, int)
    with torch.no_grad():
        for x, y in loader:
            for t, p in zip(y.numpy(), model(x).argmax(1).numpy()):
                conf[t, p] += 1
    return conf.trace() / max(conf.sum(), 1), conf


def show(name, acc, conf):
    print(f"  {name}: acc {acc:.3f}   confusion rows=true cols=pred ({'/'.join(CLASSES)})")
    print("\n".join("     " + " ".join(f"{v:5d}" for v in r) for r in conf))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--epochs", type=int, default=8)
    ap.add_argument("--batch", type=int, default=32)
    ap.add_argument("--lr", type=float, default=0.01)
    ap.add_argument("--workers", type=int, default=4)
    ap.add_argument("--init", help="fine-tune from this checkpoint instead of ImageNet")
    ap.add_argument("--cgi-frac", type=float, default=1.0, help="use only this fraction of CGI hands")
    args = ap.parse_args()
    torch.manual_seed(0); random.seed(0)

    web_train, web_val = split_webcam(webcam_items())
    cgi_train = cgi_items("train")
    cgi_train = random.Random(0).sample(cgi_train, int(len(cgi_train) * args.cgi_frac))
    # Real photos are what matters: repeat them until they are about as many as the CGI hands.
    rep = max(1, round(len(cgi_train) / max(len(web_train), 1))) if web_train else 0
    train_items = cgi_train + web_train * rep
    train_ds = RPSData(train_items, True, none_count=len(train_items) // 4)
    cgi_val = RPSData(cgi_items("test"), False, none_count=124)
    print(f"train {len(train_ds)}: cgi {len(cgi_train)} + webcam {len(web_train)} x{rep}  |  "
          f"val: cgi {len(cgi_val)}, webcam {len(web_val)} (held-out time chunks)")
    kw = dict(num_workers=args.workers, persistent_workers=args.workers > 0)
    tl = DataLoader(train_ds, args.batch, shuffle=True, drop_last=True, **kw)
    vl = DataLoader(cgi_val, 64, **kw)
    wl = DataLoader(RPSData(web_val, False, none_count=0), 64, **kw) if web_val else None

    model = CaffeResNet18(len(CLASSES))
    if args.init:
        model.load_state_dict(torch.load(args.init, map_location="cpu", weights_only=True))
        print("init from", args.init)
    else:
        load_imagenet(model, os.path.join(DOWNLOADS, "resnet18-f37072fd.pth"))
    opt = torch.optim.SGD(model.parameters(), lr=args.lr, momentum=0.9, weight_decay=1e-4, nesterov=True)
    steps = args.epochs * len(tl)
    sched = torch.optim.lr_scheduler.OneCycleLR(opt, args.lr, total_steps=steps, pct_start=0.15)
    os.makedirs(RUNS, exist_ok=True)

    best = -1
    for ep in range(args.epochs):
        model.train()
        t0, tot, correct, seen = time.time(), 0.0, 0, 0
        for it, (x, y) in enumerate(tl):
            out = model(x)
            loss = F.cross_entropy(out, y, label_smoothing=0.05)
            opt.zero_grad(); loss.backward(); opt.step(); sched.step()
            tot += loss.item() * len(y); correct += (out.argmax(1) == y).sum().item(); seen += len(y)
            if it % 20 == 0:
                print(f"  ep{ep + 1} it{it}/{len(tl)} loss {tot / seen:.3f} acc {correct / seen:.3f} "
                      f"({seen / (time.time() - t0):.1f} img/s)", flush=True)
        acc, conf = evaluate(model, vl)
        print(f"epoch {ep + 1}: train acc {correct / seen:.3f}  ({time.time() - t0:.0f}s)")
        show("val CGI", acc, conf)
        if wl is not None:                       # real photos decide which epoch is kept
            acc, conf = evaluate(model, wl)
            show("val WEBCAM (real hands)", acc, conf)
        if acc >= best:
            best = acc
            torch.save(model.state_dict(), os.path.join(RUNS, "best.pt"))
    torch.save(model.state_dict(), os.path.join(RUNS, "last.pt"))
    print(f"best val acc {best:.3f} -> {os.path.join(RUNS, 'best.pt')}")


if __name__ == "__main__":
    main()
