#!/bin/bash
# Vivado xsim regression: requant unit test, full-core bit-exact test, AXI wrapper test.
#   bash hw/sim/run_sim.sh [requant|core|axi|all]
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
HW="$(dirname "$HERE")"
BIN=/c/AMDDesignTools/2025.2/Vivado/bin
WORK="$HERE/work"
mkdir -p "$WORK"; cd "$WORK"
cp "$HW/export/wrom.mem" "$HW/export/brom.mem" .          # $readmemh default file names

RTL="$HW/rtl/fmap_ram.v $HW/rtl/rom_sync.v $HW/rtl/mac_lane.v $HW/rtl/requant.v \
     $HW/rtl/conv_engine.v $HW/rtl/tiny_cnn_core.v $HW/rtl/tiny_cnn_axi.v"

run() {   # $1 = testbench top
    echo "=== $1"
    "$BIN/xvlog.bat" -nolog -i "$HW/export" $RTL > xvlog_$1.log 2>&1 || { grep -E "ERROR" xvlog_$1.log; exit 1; }
    "$BIN/xvlog.bat" -nolog -sv "$HW/tb/$1.sv" > xvlog_$1.log 2>&1 || { grep -E "ERROR" xvlog_$1.log; exit 1; }
    "$BIN/xelab.bat" -nolog -debug off -timescale 1ns/1ps "$1" -s "$1_sim" > xvlog_$1.log 2>&1 || { grep -E "ERROR" xvlog_$1.log; exit 1; }
    "$BIN/xsim.bat" -nolog "$1_sim" -R | grep -vE "^(\*\*\*\*|  \*\*|Start|Time resolution|INFO|run|exit|$)" || true
}

case "${1:-all}" in
    requant) run tb_requant ;;
    core)    run tb_core ;;
    axi)     run tb_axi ;;
    all)     run tb_requant; run tb_core; run tb_axi ;;
esac
