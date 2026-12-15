<p align="center">
  <img src="docs/images/board_game_win.png" alt="Rock-paper-scissors game running on the AI Starter Kit" width="360">
</p>

RPS-FPGA
========

RPS-FPGA recognises rock, paper and scissors hand gestures and plays a live game on the Libertron AI Starter Kit (Zynq-7000 XC7Z020-1CLG484). The kit's camera captures the hand. A small INT8 convolutional network classifies it on a **CNN accelerator written from scratch in Verilog**, which replaces the vendor DPU. The result is drawn over the live camera image on the 7-inch LCD. The accelerator uses about 3 % of the device, classifies one 32×32 frame in 93,133 cycles (1.9 ms at 50 MHz), and matches the integer golden model bit for bit on the board for all 20 test images.

The repository holds the complete flow. It covers data capture and training on a PC, quantization with a bit-exact Python reference, RTL with simulation testbenches, Vivado 2025.2 projects in Tcl, bare-metal Vitis 2025.2 software for board verification, and the camera game. An earlier ResNet18 version is kept for the kit's Linux and DPU flow. It shares the dataset pipeline and shows why the network was redesigned for on-chip memory.

Installation and usage
----------------------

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

Prepare the training data
-------------------------

Image files are not committed. `rps/train.py` reads three sources under `rps/data/`:

| Folder | Contents |
| --- | --- |
| `cgi/train`, `cgi/test` | TensorFlow Rock-Paper-Scissors dataset (CGI hands on white, 2,520 + 372 images) |
| `webcam/<class>/` | Real hand crops of 224×224 pixels, from `rps/capture.py` |
| `background/` | Camera frames without hands, used for background compositing and the `none` class |

`rps/capture.py` is a guided recorder. It runs 8 stages of 15 seconds each (rock, paper, scissors, none, then the other hand) at 8 frames per second, and shows distance and angle prompts on screen. The original dataset contains no real hands. Models trained on it alone labelled almost every real hand as scissors. Adding 904 captured photos raised real-hand accuracy from 75.4 % to 97.8 % for ResNet18. Validation splits real photos into 16-frame time blocks, so near-identical consecutive frames never appear in both training and validation.

Class order is `rock, paper, scissors, none` everywhere: the model output, the RTL `CLASS` register and the game.

How the accelerator computes a label
------------------------------------

The network takes a 32×32 grayscale input. It applies conv 3×3 (1→8), ReLU and max-pool, then conv 3×3 (8→16), ReLU and max-pool, then conv 3×3 (16→16), ReLU and max-pool, then a fully connected layer (256→4). That is 4,636 parameters (4.5 KB of INT8 weights) and 517,120 multiply-accumulates. INT8 accuracy on held-out real hands is 89.7 %, against 91.2 % for the float model.

1. **Fix the integer arithmetic.** Each layer computes `acc = Σ w·a + b` with int8 weights, uint8 activations and a 25-bit accumulator, then requantizes as `clamp((acc·M + 2^(S−1)) >> S, 0, 255)`. Here M < 2^16 and S is a per-layer shift, so one DSP covers it. `golden_forward` in `hw/tiny_cnn.py` is the specification that the RTL must match exactly.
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

In the camera game, the ARM averages the 224×224 box at (300, 128) of each camera frame into 32×32 grayscale using 7×7 block means, then runs the accelerator. A gesture counts as played when the top-1 to top-2 logit margin stays at or above 20,000 (about 1.2 nats) for 0.5 s. The next round starts after the hand has been away for 0.5 s.

Outputs and design files
------------------------

| Path | What it contains |
| --- | --- |
| `hw/rtl/` | `tiny_cnn_axi` → `tiny_cnn_core` → `conv_engine` → `mac_lane` ×8, `requant`, `fmap_ram` ×2, `rom_sync` ×2 |
| `hw/export/` | `wrom.mem`, `brom.mem`, `tiny_cnn_params.vh`, and test vectors `img00`–`img19` with per-layer reference data |
| `hw/tb/`, `hw/sim/` | Testbenches and simulation scripts |
| `hw/vivado/`, `hw/lcdcam/` | Project and bitstream Tcl scripts, plus timing and utilization reports |
| `hw/vitis/` | Board test: driver, 20 embedded vectors, OCM linker script |
| `hw/lcdcam/sw/` | Camera game: video setup, overlay text, game loop |
| `rps/` | ResNet18 pipeline: capture, training, Caffe export, PC game demo, Vitis-AI scripts |
| `mnist_resnet18/project_rps/` | ResNet18 Linux board app for the kit's DPU image, built on Windows by `build_rps.sh` |
| `pc_test/` | Diagnosis of the original MNIST tutorial under webcam conditions |

### Porting the vendor camera design

The kit's camera, DDR and LCD logic is shipped as a Vivado 2022.2 tutorial design. `hw/lcdcam/vendor/` holds the files modified for 2025.2:

- The version check is removed, and the block design is built inside the project.
- `v_frmbuf_rd/wr` move from 2.4 to 3.0, and `v_mix` from 5.2 to 6.0, because the older versions are no longer supported for this part.
- The AXI-Stream FIFO parameters are renamed.
- The touch-controller port in the top module is reconnected, which fixes a placement error.

Register offsets were checked against the 2025.2 drivers and are unchanged. The accelerator sits at `0x4003_0000` because `0x4000_0000` is taken by the FMC registers.

Timing, resources and measured performance
------------------------------------------

| Design | Clock | WNS / WHS | LUT | BRAM | DSP |
| --- | --- | --- | --- | --- | --- |
| Accelerator, out of context | 83.333 MHz | +0.568 / +0.143 ns | 2.5 % | 2.5 % | 0.5 % |
| Board verification (PS + accelerator) | 83.333 MHz | +0.412 / +0.099 ns | 3.3 % | 2.5 % | 0.5 % |
| Camera game (full video pipeline) | 50 MHz register bus | +0.383 / +0.016 ns | 37 % | 13.6 % | 15 % |

The design first targeted 100 MHz and missed it (WNS −0.616 ns, about 94 MHz maximum). The critical path runs from the feature-map BRAM through the 8×8 multiply into the accumulator, and the multipliers had been mapped to LUTs. The clock was lowered to 83.333 MHz (IO PLL 1000 MHz / 12) rather than pipelining the MAC. One inference takes 93,133 cycles: 1.12 ms at 83 MHz, or about 1.9 ms on the 50 MHz bus in the camera design. This is well under the 33 ms frame period.

A follow-up experiment ([hw/experiments](hw/experiments/README.md)) rebuilt the MAC in two more structures with identical, bit-exact results. Mapping the multipliers to DSP48E1 closes 100 MHz with 62 % fewer LUTs (0.93 ms per image), and adding two pipeline registers in each lane raises the maximum clock to about 108 MHz. The board and camera designs still use the original LUT-multiplier version.

Validation
----------

    bash hw/sim/run_sim.sh all

`tb_requant` checks 12,045 boundary and random cases. `tb_core` compares pool1, pool2, pool3, the logits and the class for all 20 vectors against the golden model. `tb_axi` drives the full AXI register protocol. On the board, `hw/vitis/main.c` repeats the 20-image comparison through the PS. The recorded UART output is in `hw/vivado/reports/board_test_result_20of20.txt`, ending in `RESULT: 20/20 bit-exact -> PASS`. Two of the 20 images (img13, img19) disagree with their human label but agree with the golden model. These are model errors, not hardware errors. That log also prints `total 341 us`. This is a display bug, caused by a missing pair of parentheses in a timer macro, and was fixed afterwards. The real end-to-end time is about 1.36 ms.

License
-------

The code written for this project has no license file yet. Code derived from the Libertron tutorials (`hw/lcdcam/vendor/`, parts of `hw/lcdcam/sw/` and `mnist_resnet18/project_rps/`) and third-party data are listed in [THIRD_PARTY.md](THIRD_PARTY.md).
