"""
PC-side check of the MNIST ResNet18 model (tutorial "Trained Model Test" step),
without the Vitis-AI Caffe Docker: the Caffe model is loaded with OpenCV DNN.

Preprocessing follows mnist_resnet18/test/classification.py:
  load RGB [0,1] -> *255 -> BGR -> CHW, no mean subtraction, 224x224.

Usage:
  python test_model.py                       # test/images/*.jpg
  python test_model.py --src some_dir_or.jpg
  python test_model.py --dataset 200         # random sample from dataset/<digit>/
"""
import argparse
import os
import random
import sys

import cv2
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mnist_resnet18")


def load_net(model, weights):
    net = cv2.dnn.readNetFromCaffe(model, weights)
    net.setPreferableBackend(cv2.dnn.DNN_BACKEND_OPENCV)
    net.setPreferableTarget(cv2.dnn.DNN_TARGET_CPU)
    return net


def infer(net, path):
    img = cv2.imread(path, cv2.IMREAD_COLOR)  # already BGR, 0..255
    if img is None:
        raise RuntimeError(f"cannot read {path}")
    blob = cv2.dnn.blobFromImage(img, 1.0, (224, 224), (0, 0, 0), swapRB=False, crop=False)
    net.setInput(blob)
    out = net.forward().flatten()
    if out.min() < 0 or abs(out.sum() - 1.0) > 1e-3:  # no softmax layer -> apply it
        e = np.exp(out - out.max())
        out = e / e.sum()
    return out


def print_top5(path, prob, labels):
    order = prob.argsort()[::-1][:5]
    print(f"\nTop-5 of {path}\n\n            Score   Label")
    for i, k in enumerate(order):
        print(f"    Top[{i}] {prob[k]:.4f}     {labels[k]}")
    print("-----------------------------------")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=os.path.join(ROOT, "test", "images"))
    ap.add_argument("--model", default=os.path.join(ROOT, "quantize", "deploy.prototxt"))
    ap.add_argument("--weights", default=os.path.join(ROOT, "quantize", "deploy.caffemodel"))
    ap.add_argument("--label", default=os.path.join(ROOT, "test", "words.txt"))
    ap.add_argument("--dataset", type=int, default=0,
                    help="evaluate N random images from dataset/<digit>/ and report accuracy")
    args = ap.parse_args()

    labels = [l.strip() for l in open(args.label, encoding="utf-8") if l.strip()]
    net = load_net(args.model, args.weights)

    if args.dataset:
        ds = os.path.join(ROOT, "dataset")
        items = [(os.path.join(r, f), int(d)) for d in sorted(os.listdir(ds)) if d.isdigit()
                 for r, _, fs in os.walk(os.path.join(ds, d))
                 for f in fs if f.lower().endswith((".jpg", ".png", ".bmp"))]
        random.seed(0)
        sample = random.sample(items, min(args.dataset, len(items)))
        correct = sum(int(infer(net, p).argmax()) == y for p, y in sample)
        print(f"dataset accuracy: {correct}/{len(sample)} = {correct / len(sample):.2%}")
        return

    paths = ([os.path.join(args.src, f) for f in sorted(os.listdir(args.src))]
             if os.path.isdir(args.src) else [args.src])
    for p in paths:
        print_top5(p, infer(net, p), labels)


if __name__ == "__main__":
    sys.exit(main())
