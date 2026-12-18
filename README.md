<div align="center">

<img src="docs/images/board_game_win.png" alt="Rock-paper-scissors game running on the AI Starter Kit" width="360">

# ✊✋✌️ RPS-FPGA

### Rock, paper, scissors against an FPGA, on a CNN accelerator we wrote from scratch in Verilog

<img src="https://img.shields.io/badge/Zynq--7000-XC7Z020-E01F27?style=for-the-badge&logo=xilinx&logoColor=white" alt="Zynq-7000 XC7Z020"> <img src="https://img.shields.io/badge/Verilog-RTL%20from%20scratch-4B5563?style=for-the-badge" alt="Verilog RTL from scratch"> <img src="https://img.shields.io/badge/INT8-bit%20exact-2563EB?style=for-the-badge" alt="INT8 bit exact"> <img src="https://img.shields.io/badge/PyTorch-training-EE4C2C?style=for-the-badge&logo=pytorch&logoColor=white" alt="PyTorch training">

[Journey](docs/JOURNEY.md)

</div>

| 🎯 Problem | 🛠️ What I built | 📈 Result |
|:--|:--|:--|
| The kit's demo scored 98 % on its own images and **24.7 %** on a real webcam, and its DPU is a black box | A small INT8 CNN, its bit-exact golden model, and an accelerator in Verilog that replaces the DPU, driving a live camera game | Deployed INT8 CNN: **89.7 %** on held-out real hands (ResNet18: 97.8 %, 75.4 % before real photos)<br>**1.9 ms** per frame at 50 MHz, about 3 % of the chip<br>Bit-exact on the board for all 20 test images |

| | |
| --- | --- |
| Context | Hongik University, *AI Semiconductor Comprehensive Design*, Fall 2026, team of two |
| My role | Model design and training, real-hand data collection, INT8 quantization, integer golden model, Vitis board verification |
| Teammate | Jieun Han: accelerator RTL, Vivado implementation, camera and LCD integration |
| Result | Camera → accelerator → LCD running in real time on the board, 20/20 bit-exact |

## 📌 Overview

RPS-FPGA recognises rock, paper and scissors hand gestures and plays a live game on the Libertron AI Starter Kit (Zynq-7000 XC7Z020-1CLG484). The kit's camera captures the hand. A small INT8 convolutional network classifies it on a **CNN accelerator written from scratch in Verilog**, which replaces the vendor DPU. The result is drawn over the live camera image on the 7-inch LCD. The accelerator uses about 3 % of the device, classifies one 32×32 frame in 93,133 cycles (1.9 ms at 50 MHz), and matches the integer golden model bit for bit on the board for all 20 test images.

The repository holds the complete flow. It covers data capture and training on a PC, quantization with a bit-exact Python reference, RTL with simulation testbenches, Vivado 2025.2 projects in Tcl, bare-metal Vitis 2025.2 software for board verification, and the camera game. An earlier ResNet18 version is kept for the kit's Linux and DPU flow. It shares the dataset pipeline and shows why the network was redesigned for on-chip memory.

## 💡 Why this exists

> 🎥 *The board ships with a digit classifier that scores 98 %. Hold a real piece of paper in front of its camera and it gets one in four right.*

That demo hid two problems. The model had only seen clean, centred dataset images, so it fell apart on a real camera (**24.7 %** under webcam-like conditions), and the inference ran on a closed vendor block (the DPU) that teaches nothing about how a CNN is actually computed.

So we set two goals for the course project:

1. **Work on a real camera**, not just on a benchmark.
2. **Compute the network ourselves in RTL** and ship it inside a product anyone understands in two seconds.

Rock, paper, scissors won over recycling sorting and face-state detection: it reuses the camera and LCD loop, has a public starting dataset, and the demo explains itself.

**The question:** can a hand-written accelerator on a small FPGA play a real-time game against a real hand?

## 🏗️ Architecture

```mermaid
%%{init: {"htmlLabels": false}}%%
flowchart LR
    subgraph PC["🖥️ On the PC"]
        D1["📸 904 real hand photos<br/>plus CGI dataset"]:::input --> T["🧠 Train a tiny CNN<br/>PyTorch"]:::ai
        T --> Q["🔢 INT8 quantisation"]:::rule
        Q --> G["🧮 Bit-exact golden model<br/>Python integer math"]:::rule
    end
    subgraph FPGA["🔲 On the Zynq-7000"]
        C["📷 Camera frame"]:::input --> P["✂️ Crop and resize to 32 x 32"]:::hw
        P --> ACC["⚡ CNN accelerator<br/>Verilog, DSP slices"]:::hw
        W[("🗄️ Weights in BRAM")]:::store --> ACC
        ACC --> L["✊ ✋ ✌️ label"]:::out
        L --> LCD["🖼️ 7-inch LCD game<br/>player vs board"]:::out
    end
    Q -- "weights.mem" --> W
    G -.->|"same answer, bit for bit"| ACC
    classDef input fill:#FFF3E0,stroke:#FB8C00,stroke-width:2px,color:#E65100
    classDef ai fill:#EDE7F6,stroke:#7E57C2,stroke-width:2px,color:#4527A0
    classDef rule fill:#E8F5E9,stroke:#43A047,stroke-width:2px,color:#1B5E20
    classDef store fill:#E3F2FD,stroke:#1E88E5,stroke-width:2px,color:#0D47A1
    classDef out fill:#FCE4EC,stroke:#D81B60,stroke-width:2px,color:#880E4F
    classDef warn fill:#FFEBEE,stroke:#E53935,stroke-width:2px,color:#B71C1C
    classDef hw fill:#ECEFF1,stroke:#546E7A,stroke-width:2px,color:#263238
```

## 🧭 Design decisions

| Decision | Alternative we rejected | Why |
| --- | --- | --- |
| Four classes including `none` | Three gesture classes | An always-on camera sees "no hand" most of the time. The MNIST demo failed partly because it had no such class |
| Record 904 real-hand photos | Train on the CGI dataset with heavy augmentation | CGI-only training gave 75.4 % on real hands and labelled almost every hand "scissors". Real photos lifted it to 97.8 % |
| Validate on 16-frame time blocks | Random split | Consecutive frames are near-duplicates, so a random split leaks the answer and inflates accuracy |
| Tiny CNN, 4.5 KB of weights | ResNet18, about 11 MB | ResNet18 is 18× larger than on-chip memory and needs 1.8 G MACs per frame. The tiny CNN keeps every weight in BRAM |
| INT8 arithmetic | Floating point | DSP slices are integer multipliers. Accuracy cost was 91.2 % to 89.7 % |
| Golden model before RTL | Write RTL and compare final labels only | A bit-exact reference for every layer turns "wrong answer" into "wrong layer, wrong image" |
| HW/SW co-design | All in hardware, or all on the ARM | Repetitive multiply-accumulate goes to the fabric; preprocessing and game rules stay in C where they are easy to change |
| Lower the clock to 83.3 MHz | Pipeline the MAC before the demo | 1 ms of compute against a 33 ms frame left no need for speed, and changing the schedule late was the bigger risk. Revisited in the PPA experiment |

The full decision log, including what failed at each step, is in [docs/JOURNEY.md](docs/JOURNEY.md).

## 🚀 Quick start

Tools: Python 3.11+ (tested with 3.12), Vivado and Vitis 2025.2 (Windows), Git Bash for the shell scripts.

    python -m venv .venv
    .venv\Scripts\python -m pip install -r requirements.txt

**Model** (run from `hw/`):

    python tiny_cnn.py train      # float training, writes hw/runs/tiny_float.pt
    python tiny_cnn.py quant      # fold BN, calibrate, quantize -> hw/runs/tiny_int8.npz
    python tiny_cnn.py export     # ROM images, requant constants, test vectors -> hw/export/

The trained weights are committed (`hw/runs/`, `hw/export/`), so training is only needed to change the model.

**Simulation** (Git Bash, from the repository root):

    bash hw/sim/run_sim.sh all    # tb_requant, tb_core (20 images), tb_axi
    hw\sim\wave_gui.bat           # same AXI test with the xsim waveform window

**Board verification design**: accelerator alone, 83.333 MHz, program in OCM.

    cd hw/vivado
    vivado -mode batch -source create_project.tcl
    vivado -mode batch -source build_bitstream.tcl   # -> tiny_cnn_vitis/design_1_wrapper.xsa

In Vitis, create a platform from the XSA and an Empty Application. Copy `hw/vitis/*.c, *.h` into `src/`, then replace `lscript.ld` with `hw/vitis/lscript_ocm.ld`. Build, then Run with the board in JTAG boot mode and a terminal on the UART at 115200 baud. See `hw/BOARD_BRINGUP.md`.

**Camera game design**: vendor camera, DDR and LCD pipeline plus the accelerator.

    cd hw/lcdcam
    vivado -mode batch -source create_project.tcl
    vivado -mode batch -source build_bitstream.tcl   # -> rps_cam_vitis/rps_cam.xsa

Follow the same Vitis steps with `hw/lcdcam/sw/*.c, *.h` and the default linker script, which places the program in DDR. The FMC camera and LCD module must be mounted. See `hw/lcdcam/README.md`.

## 🗃️ Prepare the training data

Image files are not committed. `rps/train.py` reads three sources under `rps/data/`:

| Folder | Contents |
| --- | --- |
| `cgi/train`, `cgi/test` | TensorFlow Rock-Paper-Scissors dataset (CGI hands on white, 2,520 + 372 images) |
| `webcam/<class>/` | Real hand crops of 224×224 pixels, from `rps/capture.py` |
| `background/` | Camera frames without hands, used for background compositing and the `none` class |

`rps/capture.py` is a guided recorder. It runs 8 stages of 15 seconds each (rock, paper, scissors, none, then the other hand) at 8 frames per second, and shows distance and angle prompts on screen. The original dataset contains no real hands. Models trained on it alone labelled almost every real hand as scissors. Adding 904 captured photos raised real-hand accuracy from 75.4 % to 97.8 % for ResNet18. Validation splits real photos into 16-frame time blocks, so near-identical consecutive frames never appear in both training and validation.

Class order is `rock, paper, scissors, none` everywhere: the model output, the RTL `CLASS` register and the game.

## ⚙️ How the accelerator computes a label

The network takes a 32×32 grayscale input. It applies conv 3×3 (1→8), ReLU and max-pool, then conv 3×3 (8→16), ReLU and max-pool, then conv 3×3 (16→16), ReLU and max-pool, then a fully connected layer (256→4). That is 4,636 parameters (4.5 KB of INT8 weights) and 517,120 multiply-accumulates. INT8 accuracy on held-out real hands is 89.7 %, against 91.2 % for the float model.

1. **Fix the integer arithmetic.** Each layer computes `acc = Σ w×a + b` with int8 weights, uint8 activations and a 25-bit accumulator, then requantizes as `clamp((acc×M + 2^(S−1)) >> S, 0, 255)`. Here M < 2^16 and S is a per-layer shift, so one DSP covers it. `golden_forward` in `hw/tiny_cnn.py` is the specification that the RTL must match exactly.
2. **Reuse one set of eight MAC lanes.** `conv_engine` runs every layer on the same eight lanes, one output channel per lane. Each input pixel is read once and shared by all eight lanes. The FC layer runs on the same engine.
3. **Pool while computing.** The four outputs of a 2×2 window are computed back to back, and only their maximum is written. Feature maps alternate between two 2 KB buffers (A→B→A→B). Weights (697 × 64 bit) and biases live in on-chip ROM, so no external memory is involved. All map sizes are powers of two, so addresses come from shifts and ORs rather than multipliers.
4. **Keep the schedule simple.** Accumulate, requantize, pool and write run in sequence rather than overlapping. This costs about 20 % more cycles (64,830 → 93,133) but keeps the control logic and debugging straightforward. `hw/arch_model.py` is a cycle-level model of this schedule.

The ARM writes 1,024 pixels and starts the accelerator over AXI4-Lite. The register map is below; details are in `hw/ARCHITECTURE.md`.

| Offset | Register |
| --- | --- |
| `0x000` | CTRL: bit 0 START, bit 1 SOFT_RESET |
| `0x004` | STATUS: bit 0 BUSY, bit 1 DONE |
| `0x008` | CLASS |
| `0x010`–`0x01C` | LOGIT0–3 (signed) |
| `0x020` | CYCLES |
| `0x1000`–`0x1FFC` | IMG, one pixel per word |

In the camera game, the ARM averages the 224×224 box at (300, 128) of each camera frame into 32×32 grayscale using 7×7 block means, then runs the accelerator. A gesture counts as played when the top-1 to top-2 logit margin stays at or above 20,000 (about 1.2 nats) for 0.5 s. The next round starts after the hand has been away for 0.5 s. The margin and hold time exist because a hand moving into position produces frames where two classes score almost equally, and a per-frame decision flickers.

## 📦 Outputs and design files

| Path | What it contains |
| --- | --- |
| `hw/rtl/` | `tiny_cnn_axi` → `tiny_cnn_core` → `conv_engine` → `mac_lane` ×8, `requant`, `fmap_ram` ×2, `rom_sync` ×2 |
| `hw/export/` | `wrom.mem`, `brom.mem`, `tiny_cnn_params.vh`, and test vectors `img00`–`img19` with per-layer reference data |
| `hw/tb/`, `hw/sim/` | Testbenches and simulation scripts |
| `hw/vivado/`, `hw/lcdcam/` | Project and bitstream Tcl scripts, plus timing and utilization reports |
| `hw/vitis/` | Board test: driver, 20 embedded vectors, OCM linker script |
| `hw/lcdcam/sw/` | Camera game: video setup, overlay text, game loop |
| `hw/experiments/` | PPA follow-up: three MAC structures with reports |
| `rps/` | ResNet18 pipeline: capture, training, Caffe export, PC game demo, Vitis-AI scripts |
| `mnist_resnet18/project_rps/` | ResNet18 Linux board app for the kit's DPU image, built on Windows by `build_rps.sh` |
| `pc_test/` | Diagnosis of the original MNIST tutorial under webcam conditions |
| `docs/JOURNEY.md` | Decision log: what was tried, what failed, what changed |

### Porting the vendor camera design

The kit's camera, DDR and LCD logic is shipped as a Vivado 2022.2 tutorial design. `hw/lcdcam/vendor/` holds the files modified for 2025.2:

- The version check is removed, and the block design is built inside the project.
- `v_frmbuf_rd/wr` move from 2.4 to 3.0, and `v_mix` from 5.2 to 6.0, because the older versions are no longer supported for this part.
- The AXI-Stream FIFO parameters are renamed.
- The touch-controller port in the top module is reconnected, which fixes a placement error.

Register offsets were checked against the 2025.2 drivers and are unchanged. The accelerator sits at `0x4003_0000` because `0x4000_0000` is taken by the FMC registers.

## 📊 Evaluation

> [!IMPORTANT]
> Recording 904 real photos lifted real-hand accuracy from **75.4 %** to **97.8 %** (ResNet18). The deployed INT8 tiny CNN, 2,400x smaller, scores **89.7 %**, and the accelerator matches its integer golden model **bit for bit** on the board.

The project was evaluated on four separate questions, because a correct label from the board can hide a wrong layer, and a bit-exact accelerator can still run a bad model.

### 1. Does the model recognise real hands?

All accuracies are on held-out real-hand photos from time blocks never used in training.

| Model | Training data | Real-hand accuracy |
| --- | --- | --- |
| Vendor MNIST ResNet18 (baseline, digits) | MNIST-style digits | 98.0 % clean, 24.7 % under webcam conditions |
| ResNet18, RPS | CGI only | 75.4 % |
| ResNet18, RPS | CGI + 904 real photos | 97.8 % |
| Tiny CNN, float | CGI + real photos | 91.2 % |
| **Tiny CNN, INT8 (deployed)** | CGI + real photos | **89.7 %** |

The tiny CNN gives up about 8 points against ResNet18 in exchange for being 2,400× smaller. In the game this cost is reduced further by the 0.5 s hold rule, which needs a stable decision across about 15 frames rather than one.

### 2. Is the hardware exactly correct?

| Check | Scope | Result |
| --- | --- | --- |
| `tb_requant` | 12,045 boundary and random requantization cases | All pass |
| `tb_core` | pool1, pool2, pool3, logits and class, 20 images | Bit-exact |
| `tb_axi` | Full AXI4-Lite register protocol | Pass |
| Board (`hw/vitis/main.c`) | Same 20 images through the PS | `RESULT: 20/20 bit-exact -> PASS` |

The recorded UART output is in `hw/vivado/reports/board_test_result_20of20.txt`. Two of the 20 images (img13, img19) disagree with their human label but agree with the golden model. These are model errors, not hardware errors. That log also prints `total 341 us`. This is a display bug, caused by a missing pair of parentheses in a timer macro, and was fixed afterwards. The real end-to-end time is about 1.36 ms.

### 3. Is it fast and small enough?

| Design | Clock | WNS / WHS | LUT | BRAM | DSP |
| --- | --- | --- | --- | --- | --- |
| Accelerator, out of context | 83.333 MHz | +0.568 / +0.143 ns | 2.5 % | 2.5 % | 0.5 % |
| Board verification (PS + accelerator) | 83.333 MHz | +0.412 / +0.099 ns | 3.3 % | 2.5 % | 0.5 % |
| Camera game (full video pipeline) | 50 MHz register bus | +0.383 / +0.016 ns | 37 % | 13.6 % | 15 % |

The design first targeted 100 MHz and missed it (WNS −0.616 ns, about 94 MHz maximum). The critical path runs from the feature-map BRAM through the 8×8 multiply into the accumulator, and the multipliers had been mapped to LUTs. The clock was lowered to 83.333 MHz (IO PLL 1000 MHz / 12) rather than pipelining the MAC. One inference takes 93,133 cycles: 1.12 ms at 83 MHz, or about 1.9 ms on the 50 MHz bus in the camera design. That is about 17× faster than the 33 ms frame period of a 30 fps camera, so the accelerator is never the bottleneck of the game.

### 4. Does it work as a product?

The full camera → DDR → ARM preprocessing → accelerator → game logic → LCD overlay loop runs in real time on the board, with rock, paper and scissors recorded in demo videos. The known weak point is the camera domain: the model was trained on laptop webcam photos, and the board camera has different colour, brightness and noise.

### Limitations

- The 89.7 % figure is measured on laptop webcam photos, not on frames from the board camera.
- Power numbers in `hw/experiments` are vectorless estimates and only indicate a trend.
- The 20 hardware test vectors prove arithmetic equivalence, not model quality. Model quality is measured separately in table 1.

Run the hardware checks with:

    bash hw/sim/run_sim.sh all

## 🔭 What came next

**PPA follow-up (done).** The 83.3 MHz decision was revisited after the demo. The accelerator was rebuilt in two more structures with identical, bit-exact results ([hw/experiments](hw/experiments/README.md)). Mapping the multipliers to DSP48E1 closes 100 MHz with 62 % fewer LUTs (0.93 ms per image), and adding two pipeline registers in each lane raises the maximum clock to about 108 MHz. The board and camera designs still use the original LUT-multiplier version because that is the one verified on the board.

**Roadmap.**

1. Move the board and camera designs to the DSP version (V2), which is smaller and faster at the same function.
2. Close the camera domain gap: record frames from the board camera itself with `capture.py`, retrain, and report accuracy on board frames.
3. Pipeline the requantization shift, the next critical path, to go beyond 108 MHz.
4. For larger inputs, compute all nine taps of a 3×3 window in parallel with a line buffer (72 MACs). The current engine does not need one because memory bandwidth and MAC throughput are already matched one to one.
5. Revisit ResNet-class models with weights streamed from DDR, and compare that engine with the vendor DPU on the same board.

## 🧠 What I learned

The hardest bugs in this project were not in the Verilog. They were in the data: a demo that scored 98 % and failed at the camera, a dataset that taught "scissors", a validation split that would have hidden the problem. Building a bit-exact reference before the hardware turned every later failure into a question with one answer, and it is the habit I would keep for any model that leaves the PC.

## 📄 License

The code written for this project has no license file yet. Code derived from the Libertron tutorials (`hw/lcdcam/vendor/`, parts of `hw/lcdcam/sw/` and `mnist_resnet18/project_rps/`) and third-party data are listed in [THIRD_PARTY.md](THIRD_PARTY.md).
