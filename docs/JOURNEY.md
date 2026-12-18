Engineering journey
===================

This is the decision log behind RPS-FPGA: what we tried, what broke, what we measured, and how each result changed the next step. The README describes the finished system; this file explains how it got that shape.

The project was built for the Hongik University course *AI Semiconductor Comprehensive Design* (Fall 2026) by a two-person team. Chaewon Lee (Industrial Data Engineering) owned the model, quantization, the integer golden model and Vitis verification. Jieun Han (Electrical and Electronic Engineering) owned the accelerator RTL, Vivado implementation and the camera integration. Debugging on the board was shared.

| Stage | Question | Outcome | Next decision |
| --- | --- | --- | --- |
| 1 | Does the vendor MNIST demo work with a real camera? | 98.0 % on dataset images, 24.7 % under webcam-like conditions | Pick a task with a "none" class and real-camera data |
| 2 | Which task should replace digits? | Rock-paper-scissors | Reuse the tutorial skeleton, change the classes |
| 3 | Can a CGI dataset teach real hands? | No. 75.4 %, almost every hand became "scissors" | Record our own hands |
| 4 | How much real data is enough? | 904 photos lift ResNet18 to 97.8 % | Keep the data pipeline, question the model |
| 5 | Can ResNet18 run in our own RTL? | No. 11 MB of weights against 0.6 MB of on-chip memory | Redesign a tiny CNN that fits in BRAM |
| 6 | What arithmetic should the hardware use? | INT8, 91.2 % to 89.7 % | Write a bit-exact integer golden model first |
| 7 | Does the architecture work before RTL? | Cycle model matches golden on 20 images | Write RTL against per-layer vectors |
| 8 | Does it close timing? | 100 MHz fails by 0.616 ns | Lower the clock to 83.3 MHz, revisit later |
| 9 | Does it work on silicon? | 20/20 bit-exact on the board | Integrate the camera design |
| 10 | Can the vendor camera design be reused? | Only after porting six things to 2025.2 | Move the accelerator to 0x4003_0000 |
| 11 | What would a better MAC look like? | DSP mapping closes 100 MHz with 62 % fewer LUTs | PPA experiment, see `hw/experiments` |


1. The tutorial demo looked finished, but it was not
----------------------------------------------------

The Libertron AI Starter Kit ships an MNIST tutorial: a camera frame, a green box on the LCD, a ResNet18 on the Xilinx DPU, and a digit on screen. The tutorial assumes Ubuntu 18.04, a Vitis AI 1.2.1 Docker image and a PetaLinux SDK. We rebuilt the board application on Windows with only Vivado and Vitis 2025.2 (`build_win.sh`), confirmed the trained model on the PC (`pc_test/test_model.py`, 98.67 % on 300 dataset images), and then pointed a laptop webcam at handwritten digits (`pc_test/webcam_demo.py`).

Accuracy was poor. Instead of guessing, we degraded clean dataset images one factor at a time and pushed them through the board's own preprocessing (`pc_test/diag/robustness.py`, output in `pc_test/diag/robustness_result.txt`).

| Condition | Accuracy |
| --- | --- |
| Clean dataset image | 98.0 % |
| Stroke 4× thinner | 16.0 % |
| Digit at 35 % of the box | 8.0 % |
| Dim paper (95) with dark ink (40) | 8.0 % |
| Typical webcam: thin, small and grey together | 24.7 % |

Three causes explained almost all of it.

1. **Fixed-threshold binarization.** The board turns the box into black and white at a fixed level of 100. Under indoor light the paper is often darker than that, so the whole box turns black.
2. **Narrow training data.** The model had only seen thick, large, centred digits.
3. **No "nothing" class.** A hand, a face or an empty box was still forced into one of ten digits.

The lesson that shaped the rest of the project: a model is only as good as the gap between its training images and the real sensor, and an always-on camera demo needs a class for "no input".


2. Choosing the task
--------------------

We compared three replacements that would keep the camera, box and LCD loop of the tutorial.

| Candidate | Strength | Weakness | Decision |
| --- | --- | --- | --- |
| Rock-paper-scissors | Reuses the tutorial structure, public dataset exists, the demo explains itself | Small number of classes | **Chosen** |
| Recycling classification | Practical | We would have to collect and label every class ourselves | Dropped |
| Face state classification | Useful | Needs a face detector in front of the classifier | Dropped |

Rock-paper-scissors also lets the game logic sit on the ARM in plain C while the network runs in the fabric, which is exactly the hardware and software split the course asks for. We defined four classes, `rock, paper, scissors, none`, so that "no hand" is a legal answer rather than an error.


3. The CGI dataset trap
-----------------------

The first model was the kit's own ResNet18, retrained in PyTorch on the TensorFlow Rock-Paper-Scissors dataset (2,520 CGI hands on a white background). We cut the hands out and composited them on our own background frames, with scale ±25 %, rotation ±35 °, shifts, flips, brightness, gamma, blur and noise.

Validation on the CGI test split looked fine. On real hands it did not: whatever we showed, the model answered "scissors", and on held-out real photos it scored 75.4 %. The confusion matrices in `rps/runs_train.log` show the same pattern on the CGI side, with paper repeatedly predicted as rock. Augmentation can widen a distribution, but it cannot add skin texture, shadows or a real camera's noise.


4. Recording real hands, and validating honestly
------------------------------------------------

We wrote `rps/capture.py`, a guided recorder: eight stages of 15 seconds (rock, paper, scissors, none, then the other hand) at 8 frames per second, with on-screen prompts to change distance and angle. That gave 904 real photos.

Two details mattered more than the photo count.

1. **Time-block validation.** Consecutive frames are almost identical. A random split would put near-duplicates in both training and validation and report a number that means nothing. We split real photos into 16-frame time blocks, so a block is either entirely training or entirely validation.
2. **Weighting.** Real photos were weighted twice as heavily as CGI images during fine-tuning.

Real-hand accuracy went from 75.4 % to 97.8 % (136 held-out photos, `rps/runs_finetune.log`).


5. ResNet18 did not fit, so the network was redesigned
-----------------------------------------------------

The original plan was to keep ResNet18 and run it on the vendor DPU. Two things stopped that.

| | ResNet18 | Tiny CNN |
| --- | --- | --- |
| Input | 224×224 colour | 32×32 greyscale |
| Parameters | 11.2 M | 4,636 |
| Weights | about 11 MB | 4.5 KB |
| MACs per frame | about 1.8 G | 517 k |
| Fits in on-chip memory | No (0.6 MB available, 18× too large) | Yes |

First, the course goal was to design the compute ourselves. The DPU is a closed IP block, so using it would have meant designing nothing. Second, building our own ResNet18 engine would have required streaming weights from DDR every frame and a far more complex datapath, with 220 DSPs facing 1.8 G MACs per frame. The DPU path also needed the Vitis AI 1.2.1 Docker flow (WSL2, VT-x, a 2020 toolchain), which was the one step we could not run on our Windows setup.

So we asked a different question: what is the smallest network that still plays the game well, with every weight in on-chip memory? Three 3×3 convolutions with 8, 16 and 16 channels, each followed by ReLU and 2×2 max-pool, and a 256→4 fully connected layer. All feature map sizes are powers of two, so every address is a shift. The ResNet18 flow is kept in `rps/` and `mnist_resnet18/` because it produced the dataset pipeline and explains this decision.


6. INT8, and a golden model before any Verilog
---------------------------------------------

FPGA DSP slices are integer multipliers, so the network had to run in integer arithmetic. We folded batch normalization into the convolutions, calibrated activation ranges, and quantized to int8 weights and uint8 activations. Accuracy on held-out real hands dropped from 91.2 % (float) to 89.7 % (INT8), which we accepted.

The important decision was to write `golden_forward` in `hw/tiny_cnn.py` before writing any RTL. It defines every integer operation exactly: a 25-bit accumulator, then `clamp((acc×M + 2^(S−1)) >> S, 0, 255)` with M below 2^16 so one DSP covers the requantization. It exports every intermediate tensor of 20 test images (`acc`, `relu`, `pool` per layer, then logits). From then on, "correct" had a precise meaning, and any mismatch could be pinned to one layer of one image.


7. Proving the architecture in Python first
-------------------------------------------

`hw/arch_model.py` is a cycle-level model of the planned hardware: one set of 8 MAC lanes shared by all layers, output-channel parallelism, pooling fused into the write-back, two 2 KB ping-pong buffers, and the packed weight ROM layout. It reproduced the golden output bit for bit on all 20 images before a single module was written. Layout bugs in the weight ROM were found in Python, where they cost seconds instead of a simulation run.


8. Timing: 100 MHz failed
-------------------------

The first implementation targeted 100 MHz and missed by 0.616 ns (about 94 MHz maximum, 92 failing endpoints). The critical path ran from the feature-map BRAM through the 8×8 multiply into the accumulator, and synthesis had mapped the eight multipliers into LUTs.

We had two options: pipeline the MAC lanes, or lower the clock. Pipelining changes the schedule and every testbench expectation that depends on cycle counts, a week before the board demo. The inference took about a millisecond, with a 33 ms frame period. We lowered the clock to 83.333 MHz (IO PLL 1000 MHz / 12), which closed with +0.568 ns of slack. We also chose a sequential accumulate, requantize, pool and write schedule instead of overlapping them, which costs about 20 % in cycles (64,830 to 93,133) but keeps the control logic easy to debug. Both choices traded speed we did not need for risk we could not afford. Section 11 revisits the first one.


9. Board verification
---------------------

Verification ran in three layers, each against the same golden numbers.

1. **Python golden model.** The integer reference.
2. **RTL simulation.** `tb_requant` (12,045 boundary and random cases), `tb_core` (pool1, pool2, pool3, logits and class for all 20 images), `tb_axi` (the full register protocol).
3. **Silicon.** `hw/vitis/main.c` writes the same 20 images through AXI4-Lite and compares every logit. The UART log ends in `RESULT: 20/20 bit-exact -> PASS`, and the cycle count matches the simulation.

Two images (img13, img19) disagree with their human labels but agree with the golden model. That is a model error, not a hardware error, and the layered checks made it possible to say so with certainty. The same log printed `total 341 us`, which was wrong: a missing pair of parentheses in a timer macro. The real end-to-end time is about 1.36 ms. The bug was fixed, and the log was kept as recorded.


10. Porting the vendor camera design
-----------------------------------

The camera, DDR frame buffer and LCD pipeline came from a Vivado 2022.2 tutorial. In 2025.2 it would not build. We removed the version check, rebuilt the block design inside the project, moved `v_frmbuf_rd/wr` from 2.4 to 3.0 and `v_mix` from 5.2 to 6.0 (the older versions are unsupported for this part), renamed AXI-Stream FIFO parameters, and reconnected the touch-controller port to fix a placement error. Our accelerator was meant to sit at `0x4000_0000`, which the FMC registers already used, so it moved to `0x4003_0000`.

The game rule came from watching the live feed. A hand moving into position passes through ambiguous frames where two logits are nearly equal, and a per-frame decision flickers. A gesture therefore counts only when the top-1 to top-2 logit margin stays at or above 20,000 (about 1.2 nats) for 0.5 s, and the next round starts only after the hand has been gone for 0.5 s.


11. Follow-up: was lowering the clock the right call?
----------------------------------------------------

After the demo we rebuilt the MAC in two more structures with identical, bit-exact results and implemented each out of context (`hw/experiments/README.md`). Mapping the multipliers to DSP48E1 closes 100 MHz with 62 % fewer LUTs and 0.93 ms per image. Adding two pipeline registers per lane reaches about 108 MHz at almost no area cost, because the registers fold into the DSP. The critical path then moves to the variable shift in the requantization unit.

The answer: lowering the clock was safe, but a `use_dsp` attribute would have fixed the problem with less area and no schedule change. The board and camera designs still use the original version because they are the verified, demonstrated ones.
