

###########################################################
# Pin Constraints
###########################################################

# Camera Image
set_property IOSTANDARD LVCMOS33 [get_ports {CAM_data_in[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports CAM_hsync_in]
set_property IOSTANDARD LVCMOS33 [get_ports CAM_vsync_in]
set_property IOSTANDARD LVCMOS33 [get_ports CAM_pclk_in]
set_property PACKAGE_PIN P21 [get_ports {CAM_data_in[0]}]
set_property PACKAGE_PIN P20 [get_ports {CAM_data_in[1]}]
set_property PACKAGE_PIN L17 [get_ports {CAM_data_in[2]}]
set_property PACKAGE_PIN J22 [get_ports {CAM_data_in[3]}]
set_property PACKAGE_PIN J21 [get_ports {CAM_data_in[4]}]
set_property PACKAGE_PIN M17 [get_ports {CAM_data_in[5]}]
set_property PACKAGE_PIN R20 [get_ports {CAM_data_in[6]}]
set_property PACKAGE_PIN R21 [get_ports {CAM_data_in[7]}]
set_property PACKAGE_PIN J18 [get_ports {CAM_data_in[8]}]
set_property PACKAGE_PIN K18 [get_ports {CAM_data_in[9]}]
set_property PACKAGE_PIN J20 [get_ports {CAM_data_in[10]}]
set_property PACKAGE_PIN K21 [get_ports {CAM_data_in[11]}]
set_property PACKAGE_PIN T16 [get_ports {CAM_data_in[12]}]
set_property PACKAGE_PIN T17 [get_ports {CAM_data_in[13]}]
set_property PACKAGE_PIN N17 [get_ports {CAM_data_in[14]}]
set_property PACKAGE_PIN N18 [get_ports {CAM_data_in[15]}]
set_property PACKAGE_PIN B19 [get_ports CAM_hsync_in]
set_property PACKAGE_PIN B20 [get_ports CAM_vsync_in]
set_property PACKAGE_PIN D18 [get_ports CAM_pclk_in]

# Camera Control
set_property IOSTANDARD LVCMOS33 [get_ports CAM_rstb]
set_property IOSTANDARD LVCMOS33 [get_ports CAM_mclk_out]
set_property IOSTANDARD LVCMOS33 [get_ports CAM_IRQ_in]
set_property IOSTANDARD LVCMOS33 [get_ports CAM_I2C_scl]
set_property IOSTANDARD LVCMOS33 [get_ports CAM_I2C_sda]
set_property DRIVE 16 [get_ports CAM_I2C_scl]
set_property DRIVE 16 [get_ports CAM_I2C_sda]
set_property SLEW FAST [get_ports CAM_I2C_scl]
set_property SLEW FAST [get_ports CAM_I2C_sda]
set_property PACKAGE_PIN L22 [get_ports CAM_rstb]
set_property PACKAGE_PIN N19 [get_ports CAM_mclk_out]
set_property PACKAGE_PIN L21 [get_ports CAM_IRQ_in]
set_property PACKAGE_PIN R7 [get_ports CAM_I2C_scl]
set_property PACKAGE_PIN U7 [get_ports CAM_I2C_sda]

# LCD Image
set_property IOSTANDARD LVCMOS33 [get_ports {LCD_data_out[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports LCD_pclk_out]
set_property IOSTANDARD LVCMOS33 [get_ports LCD_hsync_out]
set_property IOSTANDARD LVCMOS33 [get_ports LCD_vsync_out]
set_property IOSTANDARD LVCMOS33 [get_ports LCD_dvalid_out]
set_property SLEW FAST [get_ports {LCD_data_out[*]}]
set_property SLEW FAST [get_ports LCD_pclk_out]
set_property SLEW FAST [get_ports LCD_hsync_out]
set_property SLEW FAST [get_ports LCD_vsync_out]
set_property SLEW FAST [get_ports LCD_dvalid_out]
set_property DRIVE 8 [get_ports {LCD_data_out[*]}]
set_property DRIVE 8 [get_ports LCD_pclk_out]
set_property DRIVE 8 [get_ports LCD_dvalid_out]
set_property DRIVE 8 [get_ports LCD_hsync_out]
set_property DRIVE 8 [get_ports LCD_vsync_out]
set_property PACKAGE_PIN F18 [get_ports {LCD_data_out[0]}]
set_property PACKAGE_PIN G19 [get_ports {LCD_data_out[1]}]
set_property PACKAGE_PIN G16 [get_ports {LCD_data_out[2]}]
set_property PACKAGE_PIN D21 [get_ports {LCD_data_out[3]}]
set_property PACKAGE_PIN G15 [get_ports {LCD_data_out[4]}]
set_property PACKAGE_PIN G21 [get_ports {LCD_data_out[5]}]
set_property PACKAGE_PIN G20 [get_ports {LCD_data_out[6]}]
set_property PACKAGE_PIN E21 [get_ports {LCD_data_out[7]}]
set_property PACKAGE_PIN A19 [get_ports {LCD_data_out[8]}]
set_property PACKAGE_PIN C22 [get_ports {LCD_data_out[9]}]
set_property PACKAGE_PIN A18 [get_ports {LCD_data_out[10]}]
set_property PACKAGE_PIN D22 [get_ports {LCD_data_out[11]}]
set_property PACKAGE_PIN E18 [get_ports {LCD_data_out[12]}]
set_property PACKAGE_PIN E20 [get_ports {LCD_data_out[13]}]
set_property PACKAGE_PIN F19 [get_ports {LCD_data_out[14]}]
set_property PACKAGE_PIN E19 [get_ports {LCD_data_out[15]}]
set_property PACKAGE_PIN B17 [get_ports {LCD_data_out[16]}]
set_property PACKAGE_PIN B16 [get_ports {LCD_data_out[17]}]
set_property PACKAGE_PIN A17 [get_ports {LCD_data_out[18]}]
set_property PACKAGE_PIN C20 [get_ports {LCD_data_out[19]}]
set_property PACKAGE_PIN A16 [get_ports {LCD_data_out[20]}]
set_property PACKAGE_PIN C18 [get_ports {LCD_data_out[21]}]
set_property PACKAGE_PIN C17 [get_ports {LCD_data_out[22]}]
set_property PACKAGE_PIN D20 [get_ports {LCD_data_out[23]}]
set_property PACKAGE_PIN L18 [get_ports LCD_pclk_out]
set_property PACKAGE_PIN J16 [get_ports LCD_hsync_out]
set_property PACKAGE_PIN J17 [get_ports LCD_vsync_out]
set_property PACKAGE_PIN D15 [get_ports LCD_dvalid_out]

# LCD Control
set_property IOSTANDARD LVCMOS33 [get_ports LCD_dith]
set_property IOSTANDARD LVCMOS33 [get_ports LCD_mode]
set_property IOSTANDARD LVCMOS33 [get_ports LCD_rstb]
set_property IOSTANDARD LVCMOS33 [get_ports LCD_shlr]
set_property IOSTANDARD LVCMOS33 [get_ports LCD_updn]
set_property IOSTANDARD LVCMOS33 [get_ports LCD_DRV_ctrl]
set_property IOSTANDARD LVCMOS33 [get_ports LCD_W_LED_ctrl]
set_property IOSTANDARD LVCMOS33 [get_ports LCD_W_LED_en]
set_property PACKAGE_PIN A21 [get_ports LCD_dith]
set_property PACKAGE_PIN E15 [get_ports LCD_mode]
set_property PACKAGE_PIN C19 [get_ports LCD_rstb]
set_property PACKAGE_PIN B15 [get_ports LCD_shlr]
set_property PACKAGE_PIN B21 [get_ports LCD_updn]
set_property PACKAGE_PIN K20 [get_ports LCD_DRV_ctrl]
set_property PACKAGE_PIN K19 [get_ports LCD_W_LED_ctrl]
set_property PACKAGE_PIN N20 [get_ports LCD_W_LED_en]

# Touch
set_property IOSTANDARD LVCMOS33 [get_ports Touch_Intr]
set_property IOSTANDARD LVCMOS33 [get_ports Touch_rstb]
set_property IOSTANDARD LVCMOS33 [get_ports Touch_I2C_scl]
set_property IOSTANDARD LVCMOS33 [get_ports Touch_I2C_sda]
set_property PULLDOWN true [get_ports Touch_Intr]
set_property PACKAGE_PIN T19 [get_ports Touch_Intr]
set_property PACKAGE_PIN R19 [get_ports Touch_rstb]
set_property PACKAGE_PIN A22 [get_ports Touch_I2C_scl]
set_property PACKAGE_PIN B22 [get_ports Touch_I2C_sda]

# PMOD
set_property IOSTANDARD LVCMOS33 [get_ports {PMOD_A[*]}]
set_property PACKAGE_PIN M21 [get_ports {PMOD_A[0]}]
set_property PACKAGE_PIN N22 [get_ports {PMOD_A[1]}]
set_property PACKAGE_PIN M20 [get_ports {PMOD_A[2]}]
set_property PACKAGE_PIN M19 [get_ports {PMOD_A[3]}]
set_property PACKAGE_PIN P22 [get_ports {PMOD_A[4]}]
set_property PACKAGE_PIN P18 [get_ports {PMOD_A[5]}]
set_property PACKAGE_PIN P17 [get_ports {PMOD_A[6]}]
set_property PACKAGE_PIN L19 [get_ports {PMOD_A[7]}]


###########################################################
# Timing Constraints
###########################################################

create_clock -period 6.734 -name cam_pclk -waveform {0.000 3.367} [get_ports CAM_pclk_in]
set_input_delay -clock [get_clocks *pclk*] -add_delay 6.734 [get_ports {{CAM_data_in[0]} {CAM_data_in[1]} {CAM_data_in[2]} {CAM_data_in[3]} {CAM_data_in[4]} {CAM_data_in[5]} {CAM_data_in[6]} {CAM_data_in[7]} {CAM_data_in[8]} {CAM_data_in[9]} {CAM_data_in[10]} {CAM_data_in[11]} {CAM_data_in[12]} {CAM_data_in[13]} {CAM_data_in[14]} {CAM_data_in[15]} CAM_hsync_in CAM_vsync_in}]


###########################################################
# ETC.
###########################################################

# EMC Exception
set_property IOB FALSE [get_cells {vid_proc_inst/VidProc_i/Peripheral/axi_emc_0/U0/EMC_CTRL_I/IO_REGISTERS_I/Mem_DQ_I_v_reg[*]}]
set_property IOB FALSE [get_cells {vid_proc_inst/VidProc_i/Peripheral/axi_emc_0/U0/EMC_CTRL_I/IO_REGISTERS_I/mem_dq_o_reg_reg[*]}]
set_property IOB FALSE [get_cells {vid_proc_inst/VidProc_i/Peripheral/axi_emc_0/U0/EMC_CTRL_I/IO_REGISTERS_I/mem_cen_reg_reg[*]}]
set_property IOB FALSE [get_cells {vid_proc_inst/VidProc_i/Peripheral/axi_emc_0/U0/EMC_CTRL_I/IO_REGISTERS_I/mem_dq_t_reg_reg[*]}]
set_property IOB FALSE [get_cells {vid_proc_inst/VidProc_i/Peripheral/axi_emc_0/U0/mem_a_int_reg[*]}]
set_property IOB FALSE [get_cells vid_proc_inst/VidProc_i/Peripheral/axi_emc_0/U0/EMC_CTRL_I/IO_REGISTERS_I/mem_wen_reg_reg]
