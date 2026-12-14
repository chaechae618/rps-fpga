#!/bin/bash
# Build the Rock-Paper-Scissors board app (mnist_resnet18/project_rps) and its SD folder.
#
# The DPU model (dpu_rps_resnet18_0.elf) comes from Vitis-AI (rps/rps_resnet18/run_vitis_ai.sh).
# Until it exists, the MNIST elf is linked as a PLACEHOLDER so the C/C++ code can still be
# compile-checked; such a build is never copied to sd_card_rps/.
#
# Usage: bash build_rps.sh [debug|release]
set -e
KIT="$(cd "$(dirname "$0")" && pwd)"
M="$KIT/mnist_resnet18"
P="$M/project_rps"
ELF="$KIT/rps/rps_resnet18/compile/dpu_rps_resnet18_0.elf"

mkdir -p "$P/libs/inference/model"
if [ -f "$ELF" ]; then
    cp "$ELF" "$P/libs/inference/model/dpu_rps_resnet18_0.elf"
    rm -f "$P/PLACEHOLDER_ELF"
    echo "[elf] using $ELF"
else
    cp "$M/compile/dpu_mnist_resnet18_0.elf" "$P/libs/inference/model/dpu_rps_resnet18_0.elf"
    echo "MNIST elf linked as placeholder - run rps/rps_resnet18/run_vitis_ai.sh in Vitis-AI" > "$P/PLACEHOLDER_ELF"
    echo "[elf] PLACEHOLDER (compile check only): $ELF not found yet"
fi
cp "$P/libs/inference/model/dpu_rps_resnet18_0.elf" "$P/main/"

PROJECT=project_rps bash "$KIT/build_win.sh" "${1:-debug}"

OUT="$KIT/sd_card_rps"
if [ -f "$P/PLACEHOLDER_ELF" ]; then
    echo
    echo "[sd] skipped: placeholder model. After Vitis-AI produces the elf, run this script again."
    exit 0
fi
rm -rf "$OUT"; mkdir -p "$OUT/libs"
cp "$M/boot/BOOT.BIN" "$M/boot/boot.scr" "$M/boot/image.ub" "$OUT/"
cp "$P/target/fmcTest" "$P/start.sh" "$M/common/NanumSquareRoundR.ttf" "$OUT/"
cp "$KIT/rps/rps_resnet18/words.txt" "$OUT/"
cp "$P"/target/libs/*.so* "$OUT/libs/"
echo "[sd] $OUT ready - copy its contents to the SD card root"
ls -l "$OUT"
