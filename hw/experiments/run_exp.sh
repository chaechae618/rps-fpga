#!/bin/bash
# PPA experiment: rebuild an accelerator variant from hw/ plus its changed RTL files,
# then run the bit-exact simulation and/or the OOC Vivado implementation.
#   bash hw/experiments/run_exp.sh <v1|v2|v3> sim
#   bash hw/experiments/run_exp.sh <v1|v2|v3> build <period_ns>     e.g. 10.000 (100 MHz), 12.000 (83.3 MHz)
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
HW="$(dirname "$HERE")"
BIN=${VIVADO_BIN:-/c/AMDDesignTools/2025.2/Vivado/bin}
V=${1:?variant v1|v2|v3}; MODE=${2:-sim}; PERIOD=${3:-10.000}
W="$HERE/work/$V"
rm -rf "$W"; mkdir -p "$W/sim"
cp -r "$HW/rtl" "$HW/export" "$HW/tb" "$W/"
cp "$HW/sim/run_sim.sh" "$W/sim/"
[ -d "$HERE/$V/rtl" ] && cp "$HERE/$V/rtl/"*.v "$W/rtl/"          # v1 = hw/rtl unchanged
case "$MODE" in
  sim)   bash "$W/sim/run_sim.sh" core; bash "$W/sim/run_sim.sh" axi ;;
  build) MHZ=$(awk "BEGIN{printf \"%d\", 1000/$PERIOD}")
         cd "$HERE" && "$BIN/vivado.bat" -mode batch -nolog -nojournal -source build_exp.tcl \
             -tclargs "$W" "$PERIOD" "${V}_${MHZ}MHz" ;;
esac
