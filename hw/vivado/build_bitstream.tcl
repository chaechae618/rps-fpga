# Synthesis -> implementation -> bitstream -> XSA for the board project created by create_project.tcl
#   vivado -mode batch -source build_bitstream.tcl
# Output: hw/vivado/tiny_cnn_vitis/design_1_wrapper.xsa (bitstream included) + timing/utilization reports
set here [file dirname [file normalize [info script]]]
open_project $here/tiny_cnn_board/tiny_cnn_board.xpr

reset_run synth_1
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1
puts "BUILD synth_1: [get_property STATUS [get_runs synth_1]]"
puts "BUILD impl_1 : [get_property STATUS [get_runs impl_1]]"

open_run impl_1
file mkdir $here/reports
report_timing_summary -file $here/reports/board_timing.rpt
report_utilization    -file $here/reports/board_utilization.rpt
set wns [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -setup]]
set whs [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -hold]]
puts "BUILD WNS=$wns WHS=$whs"

file mkdir $here/tiny_cnn_vitis
write_hw_platform -fixed -include_bit -force $here/tiny_cnn_vitis/design_1_wrapper.xsa
puts "BUILD XSA: $here/tiny_cnn_vitis/design_1_wrapper.xsa"
