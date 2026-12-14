# Creates the board-verification Vivado project (stops BEFORE synthesis):
#   Zynq PS7 + tiny_cnn_axi (RTL module reference) on M_AXI_GP0 @ 0x4000_0000, FCLK0 = 83.33 MHz
#
# Vivado Tcl console:   cd <repo>/hw/vivado
#                       source create_project.tcl
# Then: apply the AI Starter Kit PS settings (Lab 02) to ps7 - see BOARD_BRINGUP.md step 2 -
# and run Synthesis / Implementation / Generate Bitstream / Export Hardware yourself.
set here [file dirname [file normalize [info script]]]
set hw   [file dirname $here]
set proj tiny_cnn_board
set tc_proj_dir $here/$proj                  ;# short path: Windows 260-char limit

create_project $proj $tc_proj_dir -part xc7z020clg484-1 -force

# ---- sources (RTL + ROM images + parameter header)
add_files [glob $hw/rtl/*.v]
add_files -norecurse [list $hw/export/tiny_cnn_params.vh $hw/export/wrom.mem $hw/export/brom.mem]
set_property include_dirs [list $hw/export] [current_fileset]
update_compile_order -fileset sources_1

# ---- block design
create_bd_design design_1
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7 ps7]

# PS settings = Lab 02 (Libertron "Zynq GPIO Control Logic Design", step 2-2):
#   ZedBoard preset -> only UART1 + GPIO MIO, no Quad SPI, no Timer 0, DDR disabled
#   (the program runs from on-chip memory). Unlike Lab 02 the PL is used here, so
#   M_AXI_GP0, FCLK_CLK0 (83.33 MHz) and FCLK_RESET0_N stay ENABLED.
set_property CONFIG.preset {ZedBoard} $ps
set_property -dict [list \
    CONFIG.PCW_QSPI_PERIPHERAL_ENABLE {0} \
    CONFIG.PCW_QSPI_GRP_SINGLE_SS_ENABLE {0} \
    CONFIG.PCW_ENET0_PERIPHERAL_ENABLE {0} \
    CONFIG.PCW_SD0_PERIPHERAL_ENABLE {0} \
    CONFIG.PCW_USB0_PERIPHERAL_ENABLE {0} \
    CONFIG.PCW_UART1_PERIPHERAL_ENABLE {1} \
    CONFIG.PCW_UART1_BAUD_RATE {115200} \
    CONFIG.PCW_GPIO_MIO_GPIO_ENABLE {1} \
    CONFIG.PCW_TTC0_PERIPHERAL_ENABLE {0} \
    CONFIG.PCW_EN_DDR {0} \
    CONFIG.PCW_USE_M_AXI_GP0 {1} \
    CONFIG.PCW_EN_CLK0_PORT {1} \
    CONFIG.PCW_EN_RST0_PORT {1} \
    CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {83.333333} \
] $ps
# Block automation WITHOUT the board preset (Lab 02 figure 20), DDR is disabled -> FIXED_IO only
apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 \
    -config {make_external "FIXED_IO" apply_board_preset "0" Master "Disable" Slave "Disable"} $ps

create_bd_cell -type module -reference tiny_cnn_axi tiny_cnn_0
apply_bd_automation -rule xilinx.com:bd_rule:axi4 \
    -config {Master "/ps7/M_AXI_GP0" Clk "Auto"} [get_bd_intf_pins tiny_cnn_0/s_axi]
assign_bd_address
set_property offset 0x40000000 [get_bd_addr_segs ps7/Data/SEG_tiny_cnn_0_reg0]
set_property range  8K         [get_bd_addr_segs ps7/Data/SEG_tiny_cnn_0_reg0]

regenerate_bd_layout
validate_bd_design
save_bd_design

set wrapper [make_wrapper -files [get_files design_1.bd] -top]
add_files -norecurse $wrapper
set_property top design_1_wrapper [current_fileset]
update_compile_order -fileset sources_1

foreach p {preset PCW_EN_DDR PCW_UART1_PERIPHERAL_ENABLE PCW_UART1_UART1_IO PCW_UART1_BAUD_RATE
           PCW_QSPI_PERIPHERAL_ENABLE PCW_ENET0_PERIPHERAL_ENABLE PCW_SD0_PERIPHERAL_ENABLE
           PCW_USB0_PERIPHERAL_ENABLE PCW_TTC0_PERIPHERAL_ENABLE PCW_GPIO_MIO_GPIO_ENABLE
           PCW_USE_M_AXI_GP0 PCW_EN_CLK0_PORT PCW_EN_RST0_PORT PCW_ACT_FPGA0_PERIPHERAL_FREQMHZ
           PCW_CRYSTAL_PERIPHERAL_FREQMHZ PCW_APU_PERIPHERAL_FREQMHZ} {
    puts [format " PS  %-34s = %s" $p [get_property CONFIG.$p $ps]]
}
puts "=========================================================================="
puts " Project ready: $tc_proj_dir/$proj.xpr"
puts " FCLK0 = [get_property CONFIG.PCW_ACT_FPGA0_PERIPHERAL_FREQMHZ $ps] MHz,"
puts " tiny_cnn_0 @ 0x40000000 (8 KB)."
puts " NEXT: double-click ps7 and apply the AI Starter Kit PS settings (DDR3, UART MIO)"
puts "       exactly as in Lab 02, keep FCLK0 = 83.33 MHz, then run the flow."
puts "=========================================================================="
