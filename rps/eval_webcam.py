"""Accuracy of a checkpoint on real webcam photos (data/webcam). --heldout: only the time
chunks train.py keeps out of training (the honest number after fine-tuning)."""
import argparse, os, numpy as np, torch
from common import CLASSES, RUNS
from model import CaffeResNet18
from train import RPSData, webcam_items, split_webcam, evaluate, show
ap = argparse.ArgumentParser()
ap.add_argument("--ckpt", default=os.path.join(RUNS, "best.pt"))
ap.add_argument("--heldout", action="store_true")
a = ap.parse_args()
items = webcam_items()
if a.heldout:
    items = split_webcam(items)[1]
m = CaffeResNet18(len(CLASSES)); m.load_state_dict(torch.load(a.ckpt, map_location="cpu", weights_only=True))
acc, conf = evaluate(m, torch.utils.data.DataLoader(RPSData(items, False, none_count=0), 64))
show(f"{os.path.basename(a.ckpt)} on {'held-out ' if a.heldout else ''}webcam photos ({len(items)})", acc, conf)
