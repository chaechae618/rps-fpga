# Integration smoke test (NOT the board design): can tiny_cnn_axi be dropped into a Vivado block
# design as an RTL module reference?  Checks AXI4-Lite interface inference, include path,
# address assignment, BD validation and the per-IP OOC synthesis finding wrom.mem / brom.mem.
# PS7 uses default settings here - the real board design needs the AI Starter Kit PS preset.
#   vivado -mode batch -source hw/syn/bd_smoke.tcl -tclargs <scratch_dir>
set hw   [file dirname [file dirname [file normalize [info script]]]]
set dir  [lindex $argv 0]
file delete -force $dir
create_project bd_smoke $dir -part xc7z020clg484-1

add_files [glob $hw/rtl/*.v]
add_files -norecurse [list $hw/export/tiny_cnn_params.vh $hw/export/wrom.mem $hw/export/brom.mem]
set_property include_dirs [list $hw/export] [current_fileset]
update_compile_order -fileset sources_1

create_bd_design design_1
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7 ps7]
set_property CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {83.333333} $ps
set cnn [create_bd_cell -type module -reference tiny_cnn_axi tiny_cnn_0]

puts "SMOKE interfaces: [get_bd_intf_pins -of_objects $cnn]"
puts "SMOKE clock assoc: [get_property CONFIG.ASSOCIATED_BUSIF [get_bd_pins tiny_cnn_0/s_axi_aclk]]"

apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 -config {make_external "FIXED_IO, DDR" Master "Disable" Slave "Disable"} $ps
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config {Master "/ps7/M_AXI_GP0" Clk "Auto"} [get_bd_intf_pins tiny_cnn_0/s_axi]
assign_bd_address
puts "SMOKE address: [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps7/Data]]"
foreach s [get_bd_addr_segs -of_objects [get_bd_addr_spaces ps7/Data]] {
    puts "SMOKE   [get_property NAME $s] offset [get_property OFFSET $s] range [get_property RANGE $s]"
}
puts "SMOKE FCLK0 = [get_property CONFIG.PCW_ACT_FPGA0_PERIPHERAL_FREQMHZ $ps] MHz"
validate_bd_design
save_bd_design

set wrapper [make_wrapper -files [get_files design_1.bd] -top]
add_files -norecurse $wrapper
set_property top design_1_wrapper [current_fileset]
generate_target all [get_files design_1.bd]
launch_runs synth_1 -jobs 8
wait_on_run synth_1
puts "SMOKE synth_1 status: [get_property STATUS [get_runs synth_1]]"
foreach r [get_runs -filter {IS_SYNTHESIS}] {
    puts "SMOKE run $r : [get_property STATUS $r]"
}
