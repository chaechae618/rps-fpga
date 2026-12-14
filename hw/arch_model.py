"""
Cycle-level model of the accelerator in ARCHITECTURE.md - executes exactly what the RTL will:
  * reads weights only from export/wrom.mem (64-bit, 8 lanes) and biases from export/brom.mem
  * feature maps live in two flat byte buffers A/B (CHW layout), ping-pong per layer
  * loop order og > py > px > sub(2x2) > ic > ky > kx, 8 output-channel lanes in parallel
  * 2x2 max-pool fused: requant each sub-position, keep running max, write once at sub == 3
  * FC reuses lanes 0..3
Checks every exported test vector against the golden tensors (pool1/2/3, logits) and reports
the cycle count with the pipeline model (MAC issue + requant overlap + per-layer drain).

  python arch_model.py
"""
import json
import os

import numpy as np

from tiny_cnn import EXPORT, FC, LANES, LAYERS, ROM_WORDS

PIPE_FILL = 6          # S0 addr + 2 BRAM + 3 DSP stages until the first acc is valid
REQ_LAT = 4            # requant pipeline latency (mult 2, round/shift/clamp 1, max 1)


def read_mem(path, bits, signed):
    v = np.array([int(l, 16) for l in open(path) if l.strip()], np.int64)
    if signed:
        v = np.where(v >= 1 << (bits - 1), v - (1 << bits), v)
    return v


def load_rom():
    rom = np.zeros((ROM_WORDS, LANES), np.int64)
    for i, line in enumerate(open(os.path.join(EXPORT, "wrom.mem"))):
        word = int(line, 16)
        for lane in range(LANES):
            b = (word >> (8 * lane)) & 0xFF
            rom[i, lane] = b - 256 if b >= 128 else b
    return rom, read_mem(os.path.join(EXPORT, "brom.mem"), 32, True)


def params():
    p = {}
    for line in open(os.path.join(EXPORT, "tiny_cnn_params.vh")):
        if line.startswith("localparam integer L"):
            for part in line.split("localparam integer")[1:]:
                k, v = part.split("=")
                p[k.strip()] = int(v.strip(" ;\n"))
    return p


def requant(acc, M, S):
    return min(max((acc * M + (1 << (S - 1))) >> S, 0), 255)


def run(img, rom, brom, prm):
    buf = {"A": np.zeros(2048, np.int64), "B": np.zeros(2048, np.int64)}
    buf["A"][:1024] = img                               # AXI writes the image into A
    cycles, outs = 0, {}
    for L in LAYERS:
        C, K, H = L["C"], L["K"], L["H"]
        src, dst = buf[L["src"]], buf[L["dst"]]
        M, S = prm[f"L{L['q']}_M"], prm[f"L{L['q']}_S"]
        P = H // 2
        for og in range(K // LANES):
            bias = brom[L["bbase"] + og * LANES: L["bbase"] + (og + 1) * LANES]
            for py in range(P):
                for px in range(P):
                    pmax = np.zeros(LANES, np.int64)
                    for sub in range(4):
                        y, x = 2 * py + sub // 2, 2 * px + sub % 2
                        acc = bias.copy()                       # bias loaded on the first MAC
                        for ic in range(C):
                            for k in range(9):
                                yy, xx = y + k // 3 - 1, x + k % 3 - 1
                                a = src[ic * H * H + yy * H + xx] if 0 <= yy < H and 0 <= xx < H else 0
                                acc += rom[L["wbase"] + (og * C + ic) * 9 + k] * a
                        assert np.abs(acc).max() < 1 << 24
                        r = np.array([requant(int(v), M, S) for v in acc])
                        pmax = r if sub == 0 else np.maximum(pmax, r)
                        cycles += max(C * 9, LANES)             # requant overlaps next pixel
                    for lane in range(LANES):
                        dst[(og * LANES + lane) * P * P + py * P + px] = pmax[lane]
        cycles += PIPE_FILL + LANES + REQ_LAT                   # drain at end of layer
        outs[L["name"]] = dst[:K * P * P].copy()
    src = buf[FC["src"]]
    acc = brom[FC["bbase"]:FC["bbase"] + 4].copy()
    for i in range(FC["n"]):
        acc += rom[FC["wbase"] + i, :4] * src[i]
    cycles += FC["n"] + PIPE_FILL + 2                           # + argmax compare
    outs["logits"] = acc
    return outs, int(np.argmax(acc)), cycles


def main():
    rom, brom = load_rom()
    prm = params()
    index = json.load(open(os.path.join(EXPORT, "vectors", "index.json")))
    ok_all = True
    for e in index:
        d = os.path.join(EXPORT, "vectors", e["name"])
        img = read_mem(os.path.join(d, "in.mem"), 8, False)
        outs, cls, cyc = run(img, rom, brom, prm)
        checks = {f"pool{i}": np.array_equal(outs[f"L{i}"], read_mem(os.path.join(d, f"pool{i}.mem"), 8, False))
                  for i in (1, 2, 3)}
        checks["logits"] = np.array_equal(outs["logits"], read_mem(os.path.join(d, "logits.mem"), 32, True))
        ok = all(checks.values())
        ok_all &= ok
        print(f"{e['name']}  label {e['label']:8s} hw {['rock', 'paper', 'scissors', 'none'][cls]:8s} "
              f"{'BIT-EXACT' if ok else 'MISMATCH ' + str(checks)}  cycles {cyc}")
    print(f"\n{'ALL BIT-EXACT' if ok_all else 'FAIL'}  -  {cyc} cycles/frame = {cyc / 1e5:.3f} ms @100 MHz")
    return 0 if ok_all else 1


if __name__ == "__main__":
    raise SystemExit(main())
