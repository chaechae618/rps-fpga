"""
PC simulation of the board app (project/libs/inference/inference.cpp), so the demo can be
tried - and modified - before the AI Starter Kit is connected.

Board pipeline reproduced here:
  camera frame 800x480 (LCD size)
  -> crop ROI  x=300, y=128, 224x224   (INFER_BOX_*)          green box on the LCD
  -> RGB2GRAY -> threshold(100, BINARY) -> GRAY2RGB           findRoI()
  -> ResNet18 (DPU on the board, OpenCV DNN here) -> softmax -> Top-1   runResnet18()/TopK()
  -> draw "RESULT" + digit                                    draw_font()

Usage:
  python webcam_demo.py                 # laptop webcam, q / ESC to quit
  python webcam_demo.py --camera 1      # another camera
  python webcam_demo.py --image x.jpg   # still image instead of a camera
  python webcam_demo.py --selftest      # headless check, writes selftest_*.png
"""
import argparse
import glob
import os
import sys

import cv2
import numpy as np

from test_model import ROOT, load_net

# Same constants as inference.cpp / inference.h
FB_W, FB_H = 800, 480
BOX_X, BOX_Y, BOX_W, BOX_H = 300, 128, 224, 224
THRESH = 100


def preprocess(frame_bgr):
    """findRoI(): crop -> gray -> binary -> 3ch. Returns the network input image."""
    crop = frame_bgr[BOX_Y:BOX_Y + BOX_H, BOX_X:BOX_X + BOX_W]
    gray = cv2.cvtColor(crop, cv2.COLOR_BGR2GRAY)
    _, binary = cv2.threshold(gray, THRESH, 255, cv2.THRESH_BINARY)
    return cv2.cvtColor(binary, cv2.COLOR_GRAY2BGR)


def classify(net, roi_bgr):
    blob = cv2.dnn.blobFromImage(roi_bgr, 1.0, (224, 224), (0, 0, 0), swapRB=False, crop=False)
    net.setInput(blob)
    out = net.forward().flatten()
    if out.min() < 0 or abs(out.sum() - 1.0) > 1e-3:
        e = np.exp(out - out.max())
        out = e / e.sum()
    return out


def render(frame, roi, prob, labels):
    """Approximate the board LCD: green ROI box, RESULT label, Top-1 digit."""
    view = frame.copy()
    cv2.rectangle(view, (BOX_X, BOX_Y), (BOX_X + BOX_W, BOX_Y + BOX_H), (0, 255, 0), 5)
    cv2.putText(view, "RESULT", (280, 50), cv2.FONT_HERSHEY_SIMPLEX, 1.2, (0, 0, 255), 3)
    k = int(prob.argmax())
    cv2.putText(view, labels[k], (BOX_X + BOX_W + 60, BOX_Y + 160),
                cv2.FONT_HERSHEY_SIMPLEX, 5, (0, 0, 255), 10)
    cv2.putText(view, f"{prob[k]:.1%}", (BOX_X + BOX_W + 60, BOX_Y + 210),
                cv2.FONT_HERSHEY_SIMPLEX, 0.9, (0, 0, 255), 2)
    view[FB_H - 160:FB_H, 0:160] = cv2.resize(roi, (160, 160))  # what the network sees
    return view, k


def to_fb(frame):
    return cv2.resize(frame, (FB_W, FB_H))


def selftest(net, labels):
    """Paste each test digit into a white 800x480 'camera frame' at the ROI and classify."""
    ok = 0
    paths = sorted(glob.glob(os.path.join(ROOT, "test", "images", "*.jpg")))
    for p in paths:
        frame = np.full((FB_H, FB_W, 3), 255, np.uint8)
        frame[BOX_Y:BOX_Y + BOX_H, BOX_X:BOX_X + BOX_W] = cv2.imread(p)
        roi = preprocess(frame)
        prob = classify(net, roi)
        view, k = render(frame, roi, prob, labels)
        want = os.path.splitext(os.path.basename(p))[0]
        ok += labels[k] == want
        out = os.path.join(os.path.dirname(os.path.abspath(__file__)), f"selftest_{want}.png")
        cv2.imwrite(out, view)
        print(f"{os.path.basename(p)}: predicted {labels[k]} ({prob[k]:.4f})  -> {out}")
    print(f"selftest: {ok}/{len(paths)} correct")
    return 0 if ok == len(paths) else 1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--camera", type=int, default=0)
    ap.add_argument("--image")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--model", default=os.path.join(ROOT, "quantize", "deploy.prototxt"))
    ap.add_argument("--weights", default=os.path.join(ROOT, "quantize", "deploy.caffemodel"))
    args = ap.parse_args()

    labels = [l.strip() for l in open(os.path.join(ROOT, "common", "words.txt")) if l.strip()]
    net = load_net(args.model, args.weights)

    if args.selftest:
        return selftest(net, labels)

    if args.image:
        frame = to_fb(cv2.imread(args.image))
        roi = preprocess(frame)
        view, k = render(frame, roi, classify(net, roi), labels)
        print("RESULT:", labels[k])
        cv2.imshow("AI Starter Kit - MNIST (PC simulation)", view)
        cv2.waitKey(0)
        return 0

    cap = cv2.VideoCapture(args.camera, cv2.CAP_DSHOW)
    if not cap.isOpened():
        print(f"camera {args.camera} not available", file=sys.stderr)
        return 1
    print("Hold a handwritten digit (dark pen on white paper) inside the green box. q/ESC quits.")
    while True:
        ok, frame = cap.read()
        if not ok:
            break
        frame = to_fb(frame)
        roi = preprocess(frame)
        view, _ = render(frame, roi, classify(net, roi), labels)
        cv2.imshow("AI Starter Kit - MNIST (PC simulation)", view)
        if cv2.waitKey(1) & 0xFF in (ord("q"), 27):
            break
    cap.release()
    cv2.destroyAllWindows()
    return 0


if __name__ == "__main__":
    sys.exit(main())
