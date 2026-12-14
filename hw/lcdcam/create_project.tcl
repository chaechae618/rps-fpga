# Rock-Paper-Scissors camera game: Libertron "7. LCD Camera Tutorial" design (camera -> DDR frame
# buffer -> mixer -> 7" LCD) ported to Vivado 2025.2, plus our tiny_cnn_axi accelerator.
#
#   Vivado Tcl console:  cd <repo>/hw/lcdcam ; source create_project.tcl
#   batch:               vivado -mode batch -source create_project.tcl
#
# Changes vs. the vendor tutorial (all in this script / vendor/bd/VidProc_2025.tcl):
#   * VidProc.tcl version check removed, BD created inside the project, v_frmbuf_wr 2.4 -> 2.5
#   * tiny_cnn_axi added on axi_interconnect_reg (M03) in the 50 MHz register clock domain,
#     address 0x4003_0000 / 8 KB (0x4000_0000 is the vendor FMC register block)
set here   [file dirname [file normalize [info script]]]
set hw     [file dirname $here]
set vend   $here/vendor
set proj   rps_cam
set pdir   $here/$proj

create_project $proj $pdir -part xc7z020clg484-1 -force
set_property target_language Verilog [current_project]

# ---- Libertron Touch interrupt IP (tutorial 4.2)
set_property ip_repo_paths [list $vend/ip_repo] [current_project]
update_ip_catalog

# ---- HDL: vendor video/LCD/camera logic + our accelerator
add_files [glob $vend/hdl/*.v]
add_files [glob $hw/rtl/*.v]
add_files -norecurse [list $hw/export/tiny_cnn_params.vh $hw/export/wrom.mem $hw/export/brom.mem]
set_property include_dirs [list $hw/export] [current_fileset]

# ---- AXISFIFOForVideo (tutorial 4.4): AXI-Stream, independent clocks, 32-bit, TUSER 1, TLAST, depth 512
create_ip -name fifo_generator -vendor xilinx.com -library ip -module_name AXISFIFOForVideo
set_property -dict [list \
    CONFIG.INTERFACE_TYPE {AXI_STREAM} \
    CONFIG.Clock_Type_AXI {Independent_Clock} \
    CONFIG.synchronization_stages_axi {4} \
    CONFIG.TDATA_NUM_BYTES {4} \
    CONFIG.TUSER_WIDTH {1} \
    CONFIG.Enable_TLAST {true} \
    CONFIG.FIFO_Implementation_axis {Independent_Clocks_Block_RAM} \
    CONFIG.FIFO_Application_Type_axis {Data_FIFO} \
    CONFIG.Input_Depth_axis {512} \
] [get_ips AXISFIFOForVideo]
catch { set_property CONFIG.Output_Register_Type {Embedded_Reg} [get_ips AXISFIFOForVideo] }   ;# tutorial: Embedded Register
generate_target all [get_ips AXISFIFOForVideo]

update_compile_order -fileset sources_1

# ---- vendor block design (tutorial 4.3), patched for 2025.2
source $vend/bd/VidProc_2025.tcl

# ---- add the accelerator to the register bus
set ic [get_bd_cells axi_interconnect_reg]
set_property -dict [list CONFIG.NUM_MI {4} CONFIG.M03_HAS_REGSLICE {0}] $ic
create_bd_cell -type module -reference tiny_cnn_axi tiny_cnn_0
connect_bd_intf_net [get_bd_intf_pins axi_interconnect_reg/M03_AXI] [get_bd_intf_pins tiny_cnn_0/s_axi]
connect_bd_net [get_bd_pins Clk_n_Rst/reg_aclk]   [get_bd_pins axi_interconnect_reg/M03_ACLK]   [get_bd_pins tiny_cnn_0/s_axi_aclk]
connect_bd_net [get_bd_pins Clk_n_Rst/reg_aresetn] [get_bd_pins axi_interconnect_reg/M03_ARESETN] [get_bd_pins tiny_cnn_0/s_axi_aresetn]
assign_bd_address -target_address_space [get_bd_addr_spaces processing_system7_0/Data] \
    -offset 0x40030000 -range 8K [get_bd_addr_segs tiny_cnn_0/s_axi/reg0]

regenerate_bd_layout
validate_bd_design
save_bd_design

set wrapper [make_wrapper -files [get_files VidProc.bd] -top]   ;# VidProc_wrapper, instantiated by FLC_FPGA_Design_top
add_files -norecurse $wrapper

# ---- pins (tutorial 4.5) and top
add_files -fileset constrs_1 -norecurse $vend/xdc/FLC_FPGA_Design.xdc
set_property top FLC_FPGA_Design_top [current_fileset]
update_compile_order -fileset sources_1

foreach s [get_bd_addr_segs -of_objects [get_bd_addr_spaces processing_system7_0/Data]] {
    puts [format "ADDR %-55s 0x%08X  %s" [get_property NAME $s] [get_property OFFSET $s] [get_property RANGE $s]]
}
puts "PROJECT READY: $pdir/$proj.xpr  (top FLC_FPGA_Design_top)"
