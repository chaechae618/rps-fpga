# Synthesis -> implementation -> bitstream -> XSA for the camera RPS game project (rps_cam).
#   vivado -mode batch -source build_bitstream.tcl
# Output: hw/lcdcam/rps_cam_vitis/rps_cam.xsa (bitstream included) + reports/
set here [file dirname [file normalize [info script]]]
open_project $here/rps_cam/rps_cam.xpr

generate_target all [get_files VidProc.bd]
reset_run synth_1
launch_runs impl_1 -to_step write_bitstream -jobs 8
wait_on_run impl_1
puts "BUILD synth_1: [get_property STATUS [get_runs synth_1]]"
puts "BUILD impl_1 : [get_property STATUS [get_runs impl_1]]"

open_run impl_1
file mkdir $here/reports
report_timing_summary -file $here/reports/timing.rpt
report_utilization    -file $here/reports/utilization.rpt
report_utilization -hierarchical -file $here/reports/utilization_hier.rpt
set wns [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -setup]]
set whs [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -hold]]
puts "BUILD WNS=$wns WHS=$whs"

file mkdir $here/rps_cam_vitis
write_hw_platform -fixed -include_bit -force $here/rps_cam_vitis/rps_cam.xsa
puts "BUILD XSA: $here/rps_cam_vitis/rps_cam.xsa"
