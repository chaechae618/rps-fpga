# OOC synth + implementation of one accelerator variant; reports utilization, timing, power.
#   called by run_exp.sh: vivado -mode batch -source build_exp.tcl -tclargs <variant_dir> <period_ns> <tag>
set vdir   [file normalize [lindex $argv 0]]
set period [lindex $argv 1]
set tag    [lindex $argv 2]
set out    [file dirname [file normalize [info script]]]/results/$tag
file mkdir $out/build
cd $out/build                      ;# never the .mem folder (Vivado deletes add_files'd .mem copies)

read_verilog [glob $vdir/rtl/*.v]
add_files -norecurse [list $vdir/export/wrom.mem $vdir/export/brom.mem]
synth_design -top tiny_cnn_axi -part xc7z020clg484-1 -mode out_of_context -include_dirs [list $vdir/export]
create_clock -name aclk -period $period [get_ports s_axi_aclk]
opt_design
place_design
phys_opt_design
route_design

report_utilization    -file $out/utilization.rpt
report_utilization    -hierarchical -file $out/utilization_hier.rpt
report_timing_summary -file $out/timing.rpt
report_timing -max_paths 3 -sort_by slack -file $out/timing_paths.rpt
report_power          -file $out/power.rpt

set p   [get_timing_paths -max_paths 1 -nworst 1 -setup]
set wns [get_property SLACK $p]
set whs [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -hold]]
set nviol [llength [get_timing_paths -max_paths 1000 -slack_lesser_than 0 -setup]]
set lut [llength [get_cells -hier -filter {PRIMITIVE_GROUP == LUT}]]
set u [report_utilization -return_string]
proc grab {u key} { foreach l [split $u \n] { if {[regexp "^\\|\\s*$key\\s*\\|\\s*(\[0-9.\]+)\\s*\\|.*\\|\\s*(\[0-9.\]+)\\s*\\|\$" $l -> n pct]} { return "$n ($pct%)" } }; return "?" }
set pw [report_power -return_string]
regexp {Total On-Chip Power \(W\)\s*\|\s*([0-9.]+)} $pw -> ptot
regexp {Dynamic \(W\)\s*\|\s*([0-9.]+)} $pw -> pdyn
set fmax [format %.1f [expr {1000.0 / ($period - $wns)}]]
set f [open $out/summary.txt w]
puts $f "tag=$tag period=${period}ns WNS=$wns WHS=$whs failing_endpoints=$nviol Fmax~${fmax}MHz"
puts $f "LUT=[grab $u {Slice LUTs}] FF=[grab $u {Slice Registers}] BRAM=[grab $u {Block RAM Tile}] DSP=[grab $u {DSPs}]"
puts $f "Power total=${ptot}W dynamic=${pdyn}W"
puts $f "critical path: [get_property STARTPOINT_PIN $p] -> [get_property ENDPOINT_PIN $p]  levels=[get_property LOGIC_LEVELS $p]"
close $f
puts "RESULT [exec cat $out/summary.txt]"
