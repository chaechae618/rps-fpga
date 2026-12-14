"""
Collect your own training images with the webcam, framed exactly like the board app.
Real hands are what the CGI dataset lacks - this is the step that makes the model work.

  python capture.py              # guided: ~2.5 min, walks through every class twice
  python capture.py --manual     # free mode (keys below)

Guided mode: follow the text on screen. Each step counts down 3 s, then records 15 s.
Keep the hand inside the green box but keep MOVING it: closer/farther, left/right,
tilted, palm/back of hand, the other hand in the second round.

Manual keys: r = rock  p = paper  s = scissors  n = none   b = background (full frame)
             SPACE = stop   q / ESC = quit
Images go to data/webcam/<class>/<timestamp>.jpg (ROI 224x224) and data/background/.
"""
import argparse
import os
import sys
import time

import cv2
import numpy as np

from common import BOX_H, BOX_W, BOX_X, BOX_Y, DATA, crop_roi, to_fb, to_net_input

KEYS = {ord("r"): "rock", ord("p"): "paper", ord("s"): "scissors", ord("n"): "none", ord("b"): "background"}

GUIDE = [
    ("rock", "ROCK (fist) - right hand"),
    ("paper", "PAPER (open hand) - right hand"),
    ("scissors", "SCISSORS (V) - right hand"),
    ("none", "NOTHING - empty box, then face / arm / objects"),
    ("rock", "ROCK - left hand, other angles"),
    ("paper", "PAPER - left hand, fingers apart / together"),
    ("scissors", "SCISSORS - left hand, sideways / tilted"),
    ("none", "NOTHING - move around, half hand at the edge"),
]
TIPS = ["move closer", "move farther", "move left / right", "tilt your hand",
        "show palm / back", "up and down"]
COUNTDOWN, RECORD = 3.0, 15.0


def out_dir(cls):
    return os.path.join(DATA, "background") if cls == "background" else os.path.join(DATA, "webcam", cls)


def count(cls):
    d = out_dir(cls)
    return len(os.listdir(d)) if os.path.isdir(d) else 0


def save(cls, fb, now):
    d = out_dir(cls)
    os.makedirs(d, exist_ok=True)
    cv2.imwrite(os.path.join(d, f"{int(now * 1000)}.jpg"), fb if cls == "background" else crop_roi(fb))


def overlay(view, fb, lines, color):
    cv2.rectangle(view, (BOX_X, BOX_Y), (BOX_X + BOX_W, BOX_Y + BOX_H), color, 4)
    for i, (txt, scale) in enumerate(lines):
        cv2.putText(view, txt, (12, 36 + i * 34), cv2.FONT_HERSHEY_SIMPLEX, scale, (0, 0, 0), 5)
        cv2.putText(view, txt, (12, 36 + i * 34), cv2.FONT_HERSHEY_SIMPLEX, scale, color, 2)
    counts = "  ".join(f"{c}:{count(c)}" for c in ("rock", "paper", "scissors", "none"))
    cv2.putText(view, counts, (12, 468), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 2)
    view[360 - 4:480 - 4, 800 - 124:800 - 4] = cv2.resize(to_net_input(crop_roi(fb)), (120, 120))


def wait_start(cap):
    """Start screen so the first step does not run before the user is ready."""
    while True:
        ok, frame = cap.read()
        if not ok:
            return False
        fb = to_fb(frame)
        view = fb.copy()
        overlay(view, fb, [("Rock Paper Scissors - data capture", 0.8),
                           ("8 steps x 15 s. Keep the hand in the box, keep moving.", 0.6),
                           ("Press SPACE to start   (q = quit)", 0.8)], (0, 255, 0))
        cv2.imshow("RPS capture", view)
        k = cv2.waitKey(1) & 0xFF
        if k == ord(" "):
            return True
        if k in (ord("q"), 27):
            return False


def guided(cap, fps):
    if not wait_start(cap):
        return 0
    step, t0, last = 0, time.time(), 0.0
    while step < len(GUIDE):
        ok, frame = cap.read()
        if not ok:
            return 1
        fb, now = to_fb(frame), time.time()
        cls, text = GUIDE[step]
        el = now - t0
        view = fb.copy()
        if el < COUNTDOWN:
            overlay(view, fb, [(f"[{step + 1}/{len(GUIDE)}] {text}", 0.8),
                               (f"get ready... {COUNTDOWN - el:.0f}", 1.0)], (0, 255, 255))
        elif el < COUNTDOWN + RECORD:
            if now - last >= 1.0 / fps:
                save(cls, fb, now)
                last = now
            tip = TIPS[int((el - COUNTDOWN) / 2.5) % len(TIPS)]
            overlay(view, fb, [(f"REC {text}", 0.8), (f"{tip}   {COUNTDOWN + RECORD - el:.0f}s", 1.0)],
                    (0, 0, 255))
            w = int(800 * (el - COUNTDOWN) / RECORD)
            cv2.rectangle(view, (0, 474), (w, 480), (0, 0, 255), -1)
        else:
            step, t0 = step + 1, now
            continue
        cv2.imshow("RPS capture", view)
        if cv2.waitKey(1) & 0xFF in (ord("q"), 27):
            return 0
    print("done:", {c: count(c) for c in ("rock", "paper", "scissors", "none")})
    return 0


def manual(cap, fps):
    rec, last = None, 0.0
    while True:
        ok, frame = cap.read()
        if not ok:
            return 1
        fb, now = to_fb(frame), time.time()
        if rec and now - last >= 1.0 / fps:
            save(rec, fb, now)
            last = now
        view = fb.copy()
        status = f"REC {rec} ({count(rec)})" if rec else "r/p/s/n/b = record, SPACE = stop, q = quit"
        overlay(view, fb, [(status, 0.7)], (0, 0, 255) if rec else (0, 255, 0))
        cv2.imshow("RPS capture", view)
        k = cv2.waitKey(1) & 0xFF
        if k in (ord("q"), 27):
            return 0
        if k == ord(" "):
            rec = None
        elif k in KEYS:
            rec = KEYS[k]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--camera", type=int, default=0)
    ap.add_argument("--fps", type=float, default=8)
    ap.add_argument("--manual", action="store_true")
    args = ap.parse_args()
    cap = cv2.VideoCapture(args.camera, cv2.CAP_DSHOW)
    if not cap.isOpened():
        print("camera not available", file=sys.stderr)
        return 1
    try:
        return manual(cap, args.fps) if args.manual else guided(cap, args.fps)
    finally:
        cap.release()
        cv2.destroyAllWindows()


if __name__ == "__main__":
    sys.exit(main())
