"""
PC version of the board's Rock-Paper-Scissors app (project_rps/libs/inference/inference.cpp),
running the exported Caffe model (rps_resnet18/float/*) - the same files that go to Vitis-AI.

  python game_demo.py                # webcam, q / ESC quits, c resets the score
  python game_demo.py --image x.jpg  # classify one picture
  python game_demo.py --torch        # use runs/best.pt instead of the Caffe export

Game rules = gameUpdate() on the board:
  a gesture counts after RPS_STABLE_FRAMES confident (>= RPS_CONF_TH) frames in a row,
  the CPU then plays at random, and the next round starts once the box is empty again.
"""
import argparse
import os
import random
import sys

import cv2
import numpy as np

from common import (BOX_H, BOX_W, BOX_X, BOX_Y, CLASSES, PKG, RUNS, crop_roi, softmax,
                    to_fb, to_net_input)

ROCK, PAPER, SCISSORS, NONE = range(4)
MOVE_TEXT = ["ROCK", "PAPER", "SCISSORS", "-"]
RPS_CONF_TH = 0.70
RPS_STABLE_FRAMES = 4
RESULT = [("DRAW", (255, 255, 255)), ("YOU WIN!", (0, 255, 0)), ("YOU LOSE", (0, 0, 255))]


class Classifier:
    def __init__(self, use_torch):
        self.torch = use_torch
        if use_torch:
            import torch
            from model import CaffeResNet18
            self.t = torch
            self.net = CaffeResNet18(len(CLASSES))
            self.net.load_state_dict(torch.load(os.path.join(RUNS, "best.pt"), map_location="cpu", weights_only=True))
            self.net.eval()
        else:
            self.net = cv2.dnn.readNetFromCaffe(os.path.join(PKG, "float", "test.prototxt"),
                                                os.path.join(PKG, "float", "rps_resnet18.caffemodel"))

    def __call__(self, roi_bgr):
        x = to_net_input(roi_bgr).transpose(2, 0, 1)[None].astype(np.float32)
        if self.torch:
            with self.t.no_grad():
                return softmax(self.net(self.t.from_numpy(x))[0].numpy())
        self.net.setInput(x)
        return self.net.forward().flatten()


class Game:
    def __init__(self):
        self.last, self.stable, self.wait_release = -1, 0, False
        self.score = [0, 0, 0]          # draw, win, lose
        self.round = None               # (you, cpu, result)

    def update(self, prob):
        cls = int(prob.argmax())
        if prob[cls] < RPS_CONF_TH:
            cls = -1
        if cls == self.last:
            self.stable += 1
        else:
            self.last, self.stable = cls, 1
        if self.stable != RPS_STABLE_FRAMES:
            return
        if self.wait_release:
            if cls == NONE:
                self.wait_release, self.round = False, None
        elif cls >= 0 and cls != NONE:
            cpu = random.randrange(3)
            r = (cls - cpu + 3) % 3
            self.score[r] += 1
            self.round = (cls, cpu, r)
            self.wait_release = True
            print(f"[RPS] you {MOVE_TEXT[cls]}  cpu {MOVE_TEXT[cpu]}  -> {RESULT[r][0]}  "
                  f"(W{self.score[1]} L{self.score[2]} D{self.score[0]})")


def draw(view, roi, prob, game):
    """Approximate the board LCD layout (same positions as inference.cpp)."""
    f = cv2.FONT_HERSHEY_SIMPLEX
    cv2.rectangle(view, (BOX_X, BOX_Y), (BOX_X + BOX_W, BOX_Y + BOX_H), (0, 255, 0), 5)
    cv2.putText(view, "ROCK PAPER SCISSORS", (190, 60), f, 1.2, (0, 0, 255), 3)
    cv2.putText(view, "YOU", (110, 170), f, 0.9, (255, 255, 255), 2)
    cv2.putText(view, "CPU", (625, 170), f, 0.9, (255, 255, 255), 2)
    k = int(prob.argmax())
    live = f"{MOVE_TEXT[k]} {prob[k]:.0%}" if prob[k] >= RPS_CONF_TH else "..."
    cv2.putText(view, live, (305, 385), f, 0.7, (255, 255, 255), 2)
    if game.round:
        you, cpu, r = game.round
        cv2.putText(view, MOVE_TEXT[you], (20, 250), f, 1.3, (0, 0, 255), 3)
        cv2.putText(view, MOVE_TEXT[cpu], (545, 250), f, 1.3, (0, 0, 255), 3)
        cv2.putText(view, RESULT[r][0], (230, 460), f, 1.6, RESULT[r][1], 4)
    else:
        cv2.putText(view, "SHOW YOUR HAND", (235, 450), f, 1.0, (255, 255, 255), 2)
    d, w, l = game.score
    cv2.putText(view, f"W {w}   L {l}   D {d}", (550, 470), f, 0.7, (255, 255, 255), 2)
    view[FB_H_MINI:, :120] = cv2.resize(to_net_input(roi), (120, 120))   # what the net sees
    for i, (c, p) in enumerate(zip(CLASSES, prob)):                      # probability bars
        y = 290 + i * 18
        cv2.rectangle(view, (130, y - 12), (130 + int(p * 150), y), (0, 200, 255), -1)
        cv2.putText(view, c, (20, y), f, 0.45, (255, 255, 255), 1)


FB_H_MINI = 480 - 120


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--camera", type=int, default=0)
    ap.add_argument("--image")
    ap.add_argument("--torch", action="store_true")
    args = ap.parse_args()
    clf, game = Classifier(args.torch), Game()
    title = "AI Starter Kit - Rock Paper Scissors (PC simulation)"

    if args.image:
        fb = to_fb(cv2.imread(args.image))
        prob = clf(crop_roi(fb))
        print({c: round(float(p), 4) for c, p in zip(CLASSES, prob)})
        draw(fb, crop_roi(fb).copy(), prob, game)
        cv2.imshow(title, fb)
        cv2.waitKey(0)
        return 0

    cap = cv2.VideoCapture(args.camera, cv2.CAP_DSHOW)
    if not cap.isOpened():
        print("camera not available", file=sys.stderr)
        return 1
    print("Put rock / paper / scissors inside the green box. q/ESC quits, c resets the score.")
    while True:
        ok, frame = cap.read()
        if not ok:
            break
        fb = to_fb(frame)
        roi = crop_roi(fb).copy()
        prob = clf(roi)
        game.update(prob)
        draw(fb, roi, prob, game)
        cv2.imshow(title, fb)
        k = cv2.waitKey(1) & 0xFF
        if k in (ord("q"), 27):
            break
        if k == ord("c"):
            game = Game()
    cap.release()
    cv2.destroyAllWindows()
    return 0


if __name__ == "__main__":
    sys.exit(main())
