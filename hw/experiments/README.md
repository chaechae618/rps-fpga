# PPA experiment: three MAC structures, same function

The accelerator was rebuilt in three RTL structures that compute exactly the same result.
Each variant passes the same regression as the submitted design (20 images, every layer
bit-exact against the integer golden model, plus the AXI test), and each was implemented
out-of-context on the XC7Z020-1 to compare power, performance and area.

| Variant | Change | Files |
|---|---|---|
| V1 | Submitted design. The 8 multipliers are synthesized into LUTs | `hw/rtl` unchanged |
| V2 | Multiply and accumulate mapped to DSP48E1 (`use_dsp`) | `v2/rtl/mac_lane.v` |
| V3 | V2 plus two pipeline registers in each MAC lane (inputs, product) | `v3/rtl/mac_lane.v`, `v3/rtl/conv_engine.v` |

## Results (routed, OOC)

| | V1 @ 100 MHz | V1 @ 83.3 MHz (submitted) | V2 @ 100 MHz | V3 @ 100 MHz |
|---|---|---|---|---|
| WNS | **-0.616 ns (fails)** | +0.568 ns | +0.153 ns | **+0.705 ns** |
| Failing endpoints | 92 | 0 | 0 | 0 |
| Fmax (approx.) | 94 MHz | 87.5 MHz | 101.6 MHz | **107.6 MHz** |
| LUT | 1,375 (2.58%) | 1,336 (2.51%) | **519 (0.98%)** | 526 (0.99%) |
| FF | 663 | 663 | **335** | 338 |
| DSP48E1 | 1 | 1 | 9 | 9 |
| BRAM tiles | 3.5 | 3.5 | 3.5 | 3.5 |
| Cycles per image | 93,133 | 93,133 | 93,133 | 96,463 |
| Latency per image | - | 1.12 ms | **0.93 ms** | 0.96 ms |
| Dynamic power | 0.025 W | 0.020 W | 0.021 W | **0.019 W** |
| Critical path | BRAM -> multiply -> accumulate (13 levels) | same | requant shift (11 levels) | requant shift (11 levels) |

Power is a vectorless OOC estimate (confidence Low); use it for the trend only.

## What the numbers show

1. **V1 -> V2.** Moving the eight 8x8 multipliers from LUTs into DSP48E1 slices costs 8 DSPs
   and saves 62% of the LUTs and 49% of the flip-flops. The BRAM-multiply-accumulate path
   disappears from the critical path, so the design closes at 100 MHz (1.12 ms -> 0.93 ms).
2. **V2 -> V3.** Two pipeline registers cut that path into three. Slack grows from 0.153 ns
   to 0.705 ns at almost no area cost, because the registers are absorbed into the DSP48E1
   (AREG/BREG/MREG): only 3 extra FFs. Each output pixel now waits two more cycles for the
   pipeline to drain, so the cycle count rises 3.6%.
3. **Next bottleneck.** In V2 and V3 the critical path moves to the variable shift in the
   requantization unit, the next stage to pipeline for a higher clock.
4. Pipelining pays off only when the clock goes up: at the same 100 MHz V3 is 3.6% slower
   than V2. For this system V2 is the best balance of area and speed.

Why no line buffer: the engine reads one activation per cycle and feeds it to all 8 lanes,
so memory bandwidth and MAC throughput are already matched 1:1. A line buffer only helps
once all 9 taps of a 3x3 window are computed in parallel (72 MACs).

## Reproduce

```bash
bash hw/experiments/run_exp.sh v2 sim            # 20-image bit-exact + AXI test
bash hw/experiments/run_exp.sh v2 build 10.000   # implement at 100 MHz -> results/v2_100MHz/
```

Each `results/<variant>_<clock>/` folder holds `utilization.rpt`, `utilization_hier.rpt`,
`timing.rpt`, `timing_paths.rpt`, `power.rpt` and a one-file `summary.txt`.
V2 and V3 are accelerator-only experiments; the board and camera designs use V1.
