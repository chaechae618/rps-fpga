"""
Shared settings for the Rock-Paper-Scissors variant of the AI Starter Kit MNIST example.
Everything here must stay identical to project_rps/libs/inference/inference.cpp.
"""
import os

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
KIT = os.path.dirname(HERE)

# Class order = words.txt order = fc1000 output order on the board.
CLASSES = ["rock", "paper", "scissors", "none"]

# Board LCD / camera frame and the inference box (same values as the MNIST app).
FB_W, FB_H = 800, 480
BOX_X, BOX_Y, BOX_W, BOX_H = 300, 128, 224, 224
INPUT = 224

DATA = os.path.join(HERE, "data")              # training data root
DOWNLOADS = os.path.join(HERE, "downloads")
RUNS = os.path.join(HERE, "runs")              # PyTorch checkpoints
PKG = os.path.join(HERE, "rps_resnet18")       # Caffe/Vitis-AI package (like mnist_resnet18/)


def to_net_input(img_bgr):
    """Board findRoI() for RPS: ROI -> gray -> 3 identical channels, raw 0..255.
    Gray makes the model independent of the camera's RGB/BGR order and of skin colour."""
    if img_bgr.shape[:2] != (INPUT, INPUT):
        img_bgr = cv2.resize(img_bgr, (INPUT, INPUT), interpolation=cv2.INTER_AREA)
    gray = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2GRAY)
    return cv2.cvtColor(gray, cv2.COLOR_GRAY2BGR)


def crop_roi(frame_fb):
    return frame_fb[BOX_Y:BOX_Y + BOX_H, BOX_X:BOX_X + BOX_W]


def to_fb(frame):
    return cv2.resize(frame, (FB_W, FB_H))


def softmax(x):
    e = np.exp(x - x.max())
    return e / e.sum()
