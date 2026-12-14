# Out-of-context synthesis + implementation of the AXI accelerator for XC7Z020-1 @ 83.3 MHz (PS FCLK0 = 1000 MHz IO PLL / 12).
# Reports: hw/syn/out/{utilization,timing,timing_paths}.rpt
#   vivado -mode batch -source hw/syn/build.tcl
set here   [file dirname [file normalize [info script]]]
set hw     [file dirname $here]
set out    $here/out
file mkdir $out/build
# Work in a separate directory: synth_design copies the add_files'd .mem files into the working
# directory and deletes the copies afterwards - if the working directory were hw/export itself,
# that cleanup deletes the originals (observed with Vivado 2025.2).
cd $out/build

read_verilog [glob $hw/rtl/*.v]
add_files -norecurse [list $hw/export/wrom.mem $hw/export/brom.mem]

synth_design -top tiny_cnn_axi -part xc7z020clg484-1 -mode out_of_context \
             -include_dirs [list $hw/export]

create_clock -name aclk -period 12.000 [get_ports s_axi_aclk]

opt_design
place_design
phys_opt_design
route_design

report_utilization    -file $out/utilization.rpt
report_utilization    -hierarchical -file $out/utilization_hier.rpt
report_timing_summary -file $out/timing.rpt
report_timing -max_paths 5 -sort_by slack -file $out/timing_paths.rpt
write_checkpoint -force $out/tiny_cnn_axi_routed.dcp

set wns [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -setup]]
set whs [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -hold]]
puts "RESULT WNS=$wns WHS=$whs  (Fmax ~ [format %.1f [expr {1000.0 / (12.0 - $wns)}]] MHz)"
