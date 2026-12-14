
################################################################
# This is a generated script based on design: VidProc
#
# Though there are limitations about the generated script,
# the main purpose of this utility is to make learning
# IP Integrator Tcl commands easier.
################################################################

namespace eval _tcl {
proc get_script_folder {} {
   set script_path [file normalize [info script]]
   set script_folder [file dirname $script_path]
   return $script_folder
}
}
variable script_folder
set script_folder [_tcl::get_script_folder]

################################################################
# Check if script is running in correct Vivado version.
################################################################
set scripts_vivado_version [version -short] ;# patched: originally 2022.2
set current_vivado_version [version -short]

if { [string first $scripts_vivado_version $current_vivado_version] == -1 } {
   puts ""
   catch {common::send_gid_msg -ssname BD::TCL -id 2041 -severity "ERROR" "This script was generated using Vivado <$scripts_vivado_version> and is being run in <$current_vivado_version> of Vivado. Please run the script in Vivado <$scripts_vivado_version> then open the design in Vivado <$current_vivado_version>. Upgrade the design by running \"Tools => Report => Report IP Status...\", then run write_bd_tcl to create an updated script."}

   return 1
}

################################################################
# START
################################################################

# To test this script, run the following commands from Vivado Tcl console:
# source VidProc_script.tcl

# If there is no project opened, this script will create a
# project, but make sure you do not have an existing project
# <./myproj/project_1.xpr> in the current working folder.

set list_projs [get_projects -quiet]
if { $list_projs eq "" } {
   create_project project_1 myproj -part xc7z020clg484-1
}


# CHANGE DESIGN NAME HERE
variable design_name
set design_name VidProc

# This script was generated for a remote BD. To create a non-remote design,
# change the variable <run_remote_bd_flow> to <0>.

set run_remote_bd_flow 0 ;# patched: create BD inside the project
if { $run_remote_bd_flow == 1 } {
  # Set the reference directory for source file relative paths (by default 
  # the value is script directory path)
  set origin_dir ./bd

  # Use origin directory path location variable, if specified in the tcl shell
  if { [info exists ::origin_dir_loc] } {
     set origin_dir $::origin_dir_loc
  }

  set str_bd_folder [file normalize ${origin_dir}]
  set str_bd_filepath ${str_bd_folder}/${design_name}/${design_name}.bd

  # Check if remote design exists on disk
  if { [file exists $str_bd_filepath ] == 1 } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2030 -severity "ERROR" "The remote BD file path <$str_bd_filepath> already exists!"}
     common::send_gid_msg -ssname BD::TCL -id 2031 -severity "INFO" "To create a non-remote BD, change the variable <run_remote_bd_flow> to <0>."
     common::send_gid_msg -ssname BD::TCL -id 2032 -severity "INFO" "Also make sure there is no design <$design_name> existing in your current project."

     return 1
  }

  # Check if design exists in memory
  set list_existing_designs [get_bd_designs -quiet $design_name]
  if { $list_existing_designs ne "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2033 -severity "ERROR" "The design <$design_name> already exists in this project! Will not create the remote BD <$design_name> at the folder <$str_bd_folder>."}

     common::send_gid_msg -ssname BD::TCL -id 2034 -severity "INFO" "To create a non-remote BD, change the variable <run_remote_bd_flow> to <0> or please set a different value to variable <design_name>."

     return 1
  }

  # Check if design exists on disk within project
  set list_existing_designs [get_files -quiet */${design_name}.bd]
  if { $list_existing_designs ne "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2035 -severity "ERROR" "The design <$design_name> already exists in this project at location:
    $list_existing_designs"}
     catch {common::send_gid_msg -ssname BD::TCL -id 2036 -severity "ERROR" "Will not create the remote BD <$design_name> at the folder <$str_bd_folder>."}

     common::send_gid_msg -ssname BD::TCL -id 2037 -severity "INFO" "To create a non-remote BD, change the variable <run_remote_bd_flow> to <0> or please set a different value to variable <design_name>."

     return 1
  }

  # Now can create the remote BD
  # NOTE - usage of <-dir> will create <$str_bd_folder/$design_name/$design_name.bd>
  create_bd_design -dir $str_bd_folder $design_name
} else {

  # Create regular design
  if { [catch {create_bd_design $design_name} errmsg] } {
     common::send_gid_msg -ssname BD::TCL -id 2038 -severity "INFO" "Please set a different value to variable <design_name>."

     return 1
  }
}

current_bd_design $design_name

set bCheckIPsPassed 1
##################################################################
# CHECK IPs
##################################################################
set bCheckIPs 1
if { $bCheckIPs == 1 } {
   set list_check_ips "\ 
xilinx.com:user:Touch_Intr_ctrl:1.0\
xilinx.com:ip:processing_system7:5.5\
xilinx.com:ip:xlconcat:2.1\
xilinx.com:ip:xlconstant:1.1\
xilinx.com:ip:clk_wiz:6.0\
xilinx.com:ip:proc_sys_reset:5.0\
xilinx.com:ip:axi_gpio:2.0\
xilinx.com:ip:axi_emc:3.0\
xilinx.com:ip:axis_data_fifo:2.0\
xilinx.com:ip:axis_subset_converter:1.1\
xilinx.com:ip:v_proc_ss:2.3\
xilinx.com:ip:v_frmbuf_rd:3.0\
xilinx.com:ip:v_frmbuf_wr:3.0\
xilinx.com:ip:v_mix:6.0\
xilinx.com:ip:v_tpg:8.2\
xilinx.com:ip:xlslice:1.0\
"

   set list_ips_missing ""
   common::send_gid_msg -ssname BD::TCL -id 2011 -severity "INFO" "Checking if the following IPs exist in the project's IP catalog: $list_check_ips ."

   foreach ip_vlnv $list_check_ips {
      set ip_obj [get_ipdefs -all $ip_vlnv]
      if { $ip_obj eq "" } {
         lappend list_ips_missing $ip_vlnv
      }
   }

   if { $list_ips_missing ne "" } {
      catch {common::send_gid_msg -ssname BD::TCL -id 2012 -severity "ERROR" "The following IPs are not found in the IP Catalog:\n  $list_ips_missing\n\nResolution: Please add the repository containing the IP(s) to the project." }
      set bCheckIPsPassed 0
   }

}

if { $bCheckIPsPassed != 1 } {
  common::send_gid_msg -ssname BD::TCL -id 2023 -severity "WARNING" "Will not continue with creation of design due to the error(s) above."
  return 3
}

##################################################################
# DESIGN PROCs
##################################################################


# Hierarchical cell: module_reset
proc create_hier_cell_module_reset { parentCell nameHier } {

  variable script_folder

  if { $parentCell eq "" || $nameHier eq "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2092 -severity "ERROR" "create_hier_cell_module_reset() - Empty argument(s)!"}
     return
  }

  # Get object for parentCell
  set parentObj [get_bd_cells $parentCell]
  if { $parentObj == "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2090 -severity "ERROR" "Unable to find parent cell <$parentCell>!"}
     return
  }

  # Make sure parentObj is hier blk
  set parentType [get_property TYPE $parentObj]
  if { $parentType ne "hier" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2091 -severity "ERROR" "Parent <$parentObj> has TYPE = <$parentType>. Expected to be <hier>."}
     return
  }

  # Save current instance; Restore later
  set oldCurInst [current_bd_instance .]

  # Set parent object as current
  current_bd_instance $parentObj

  # Create cell and set as current instance
  set hier_obj [create_bd_cell -type hier $nameHier]
  current_bd_instance $hier_obj

  # Create interface pins

  # Create pins
  create_bd_pin -dir O -from 0 -to 0 rst_cam_rd
  create_bd_pin -dir O -from 0 -to 0 rst_cam_wr
  create_bd_pin -dir O -from 0 -to 0 rst_csc
  create_bd_pin -dir I -from 5 -to 0 rst_in
  create_bd_pin -dir O -from 0 -to 0 rst_mix
  create_bd_pin -dir O -from 0 -to 0 rst_proc_wr
  create_bd_pin -dir O -from 0 -to 0 rst_tpg

  # Create instance: ap_rst_cam_rd, and set properties
  set ap_rst_cam_rd [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 ap_rst_cam_rd ]
  set_property -dict [list \
    CONFIG.DIN_FROM {2} \
    CONFIG.DIN_TO {2} \
    CONFIG.DIN_WIDTH {6} \
    CONFIG.DOUT_WIDTH {1} \
  ] $ap_rst_cam_rd


  # Create instance: ap_rst_cam_wr, and set properties
  set ap_rst_cam_wr [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 ap_rst_cam_wr ]
  set_property -dict [list \
    CONFIG.DIN_FROM {0} \
    CONFIG.DIN_TO {0} \
    CONFIG.DIN_WIDTH {6} \
    CONFIG.DOUT_WIDTH {1} \
  ] $ap_rst_cam_wr


  # Create instance: ap_rst_csc, and set properties
  set ap_rst_csc [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 ap_rst_csc ]
  set_property -dict [list \
    CONFIG.DIN_FROM {4} \
    CONFIG.DIN_TO {4} \
    CONFIG.DIN_WIDTH {6} \
    CONFIG.DOUT_WIDTH {1} \
  ] $ap_rst_csc


  # Create instance: ap_rst_mix, and set properties
  set ap_rst_mix [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 ap_rst_mix ]
  set_property -dict [list \
    CONFIG.DIN_FROM {3} \
    CONFIG.DIN_TO {3} \
    CONFIG.DIN_WIDTH {6} \
    CONFIG.DOUT_WIDTH {1} \
  ] $ap_rst_mix


  # Create instance: ap_rst_proc_wr, and set properties
  set ap_rst_proc_wr [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 ap_rst_proc_wr ]
  set_property -dict [list \
    CONFIG.DIN_FROM {1} \
    CONFIG.DIN_TO {1} \
    CONFIG.DIN_WIDTH {6} \
    CONFIG.DOUT_WIDTH {1} \
  ] $ap_rst_proc_wr


  # Create instance: ap_rst_tpg, and set properties
  set ap_rst_tpg [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlslice:1.0 ap_rst_tpg ]
  set_property -dict [list \
    CONFIG.DIN_FROM {5} \
    CONFIG.DIN_TO {5} \
    CONFIG.DIN_WIDTH {6} \
    CONFIG.DOUT_WIDTH {1} \
  ] $ap_rst_tpg


  # Create port connections
  connect_bd_net -net Din_1 [get_bd_pins rst_in] [get_bd_pins ap_rst_cam_rd/Din] [get_bd_pins ap_rst_cam_wr/Din] [get_bd_pins ap_rst_csc/Din] [get_bd_pins ap_rst_mix/Din] [get_bd_pins ap_rst_proc_wr/Din] [get_bd_pins ap_rst_tpg/Din]
  connect_bd_net -net ap_rst_bg_rd_Dout [get_bd_pins rst_mix] [get_bd_pins ap_rst_mix/Dout]
  connect_bd_net -net ap_rst_cam_rd_Dout [get_bd_pins rst_cam_rd] [get_bd_pins ap_rst_cam_rd/Dout]
  connect_bd_net -net ap_rst_cam_wr_rd_Dout [get_bd_pins rst_cam_wr] [get_bd_pins ap_rst_cam_wr/Dout]
  connect_bd_net -net ap_rst_csc1_Dout [get_bd_pins rst_tpg] [get_bd_pins ap_rst_tpg/Dout]
  connect_bd_net -net ap_rst_mix1_Dout [get_bd_pins rst_csc] [get_bd_pins ap_rst_csc/Dout]
  connect_bd_net -net ap_rst_proc_wr_Dout [get_bd_pins rst_proc_wr] [get_bd_pins ap_rst_proc_wr/Dout]

  # Restore current instance
  current_bd_instance $oldCurInst
}

# Hierarchical cell: VideoPipeline
proc create_hier_cell_VideoPipeline { parentCell nameHier } {

  variable script_folder

  if { $parentCell eq "" || $nameHier eq "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2092 -severity "ERROR" "create_hier_cell_VideoPipeline() - Empty argument(s)!"}
     return
  }

  # Get object for parentCell
  set parentObj [get_bd_cells $parentCell]
  if { $parentObj == "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2090 -severity "ERROR" "Unable to find parent cell <$parentCell>!"}
     return
  }

  # Make sure parentObj is hier blk
  set parentType [get_property TYPE $parentObj]
  if { $parentType ne "hier" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2091 -severity "ERROR" "Parent <$parentObj> has TYPE = <$parentType>. Expected to be <hier>."}
     return
  }

  # Save current instance; Restore later
  set oldCurInst [current_bd_instance .]

  # Set parent object as current
  current_bd_instance $parentObj

  # Create cell and set as current instance
  set hier_obj [create_bd_cell -type hier $nameHier]
  current_bd_instance $hier_obj

  # Create interface pins
  create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:aximm_rtl:1.0 M00_AXI

  create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:axis_rtl:1.0 m_axis_cam_out

  create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 s_axi_csc_cam

  create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 s_axi_mix

  create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 s_axi_rd_cam

  create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 s_axi_tpg

  create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 s_axi_wr_cam

  create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 s_axi_wr_proc

  create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 s_axis_cam_in

  create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 s_axis_vid_proc


  # Create pins
  create_bd_pin -dir I -type rst INTERCONNECT_ARESETN
  create_bd_pin -dir I -type rst S_ARESETN
  create_bd_pin -dir I -type clk m_axi_aclk
  create_bd_pin -dir O -type intr mix_intr
  create_bd_pin -dir O -type intr rd_cam_intr
  create_bd_pin -dir I -from 5 -to 0 reset_in
  create_bd_pin -dir O -type intr tpg_intr
  create_bd_pin -dir O -type intr wr_cam_intr
  create_bd_pin -dir O -type intr wr_proc_intr

  # Create instance: axi_interconnect_video, and set properties
  set axi_interconnect_video [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_video ]
  set_property -dict [list \
    CONFIG.M00_HAS_DATA_FIFO {0} \
    CONFIG.M00_HAS_REGSLICE {3} \
    CONFIG.NUM_MI {1} \
    CONFIG.NUM_SI {4} \
    CONFIG.S00_HAS_REGSLICE {0} \
    CONFIG.S01_HAS_REGSLICE {0} \
    CONFIG.S02_HAS_REGSLICE {0} \
    CONFIG.S03_HAS_REGSLICE {0} \
  ] $axi_interconnect_video


  # Create instance: axis_data_fifo_cam, and set properties
  set axis_data_fifo_cam [ create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.0 axis_data_fifo_cam ]

  # Create instance: axis_subset_converter_0, and set properties
  set axis_subset_converter_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:axis_subset_converter:1.1 axis_subset_converter_0 ]
  set_property -dict [list \
    CONFIG.M_HAS_TKEEP {1} \
    CONFIG.M_HAS_TLAST {1} \
    CONFIG.M_HAS_TREADY {1} \
    CONFIG.M_HAS_TSTRB {1} \
    CONFIG.M_TDATA_NUM_BYTES {3} \
    CONFIG.M_TDEST_WIDTH {1} \
    CONFIG.M_TID_WIDTH {1} \
    CONFIG.M_TUSER_WIDTH {1} \
    CONFIG.S_HAS_TKEEP {1} \
    CONFIG.S_HAS_TLAST {1} \
    CONFIG.S_HAS_TREADY {1} \
    CONFIG.S_HAS_TSTRB {1} \
    CONFIG.S_TDATA_NUM_BYTES {3} \
    CONFIG.S_TDEST_WIDTH {1} \
    CONFIG.S_TID_WIDTH {1} \
    CONFIG.S_TUSER_WIDTH {1} \
    CONFIG.TDATA_REMAP {{tdata[15:8], tdata[23:16], tdata[7:0]}} \
    CONFIG.TDEST_REMAP {tdest[0:0]} \
    CONFIG.TID_REMAP {tid[0:0]} \
    CONFIG.TKEEP_REMAP {tkeep[2:0]} \
    CONFIG.TLAST_REMAP {tlast[0]} \
    CONFIG.TSTRB_REMAP {tstrb[2:0]} \
    CONFIG.TUSER_REMAP {tuser[0:0]} \
  ] $axis_subset_converter_0


  # Create instance: const_low, and set properties
  set const_low [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 const_low ]
  set_property CONFIG.CONST_VAL {0} $const_low


  # Create instance: module_reset
  create_hier_cell_module_reset $hier_obj module_reset

  # Create instance: v_csc_cam, and set properties
  set v_csc_cam [ create_bd_cell -type ip -vlnv xilinx.com:ip:v_proc_ss:2.3 v_csc_cam ]
  set_property -dict [list \
    CONFIG.C_AXIMM_DATA_WIDTH {64} \
    CONFIG.C_COLORSPACE_SUPPORT {1} \
    CONFIG.C_CSC_ENABLE_WINDOW {false} \
    CONFIG.C_DEINT_MOTION_ADAPTIVE {false} \
    CONFIG.C_ENABLE_DMA {false} \
    CONFIG.C_ENABLE_INTERLACED {false} \
    CONFIG.C_H_CHROMA_ALGORITHM {0} \
    CONFIG.C_MAX_COLS {1920} \
    CONFIG.C_MAX_DATA_WIDTH {8} \
    CONFIG.C_MAX_ROWS {1080} \
    CONFIG.C_SAMPLES_PER_CLK {1} \
    CONFIG.C_SCALER_ALGORITHM {0} \
    CONFIG.C_TOPOLOGY {3} \
  ] $v_csc_cam


  # Create instance: v_frmbuf_rd_cam, and set properties
  set v_frmbuf_rd_cam [ create_bd_cell -type ip -vlnv xilinx.com:ip:v_frmbuf_rd:3.0 v_frmbuf_rd_cam ]
  set_property -dict [list \
    CONFIG.AXIMM_DATA_WIDTH {64} \
    CONFIG.C_M_AXI_MM_VIDEO_DATA_WIDTH {64} \
    CONFIG.HAS_BGR8 {1} \
    CONFIG.HAS_BGRX8 {0} \
    CONFIG.HAS_RGB8 {1} \
    CONFIG.HAS_RGBX8 {0} \
    CONFIG.HAS_UYVY8 {0} \
    CONFIG.HAS_YUYV8 {0} \
    CONFIG.HAS_Y_UV8 {0} \
    CONFIG.MAX_COLS {1920} \
    CONFIG.MAX_NR_PLANES {1} \
    CONFIG.MAX_ROWS {1080} \
    CONFIG.SAMPLES_PER_CLOCK {1} \
  ] $v_frmbuf_rd_cam


  # Create instance: v_frmbuf_wr_cam, and set properties
  set v_frmbuf_wr_cam [ create_bd_cell -type ip -vlnv xilinx.com:ip:v_frmbuf_wr:3.0 v_frmbuf_wr_cam ]
  set_property -dict [list \
    CONFIG.AXIMM_DATA_WIDTH {64} \
    CONFIG.C_M_AXI_MM_VIDEO_DATA_WIDTH {64} \
    CONFIG.HAS_BGR8 {1} \
    CONFIG.HAS_BGRX8 {0} \
    CONFIG.HAS_RGB8 {1} \
    CONFIG.HAS_RGBX8 {0} \
    CONFIG.HAS_UYVY8 {0} \
    CONFIG.HAS_YUYV8 {0} \
    CONFIG.HAS_Y_UV8 {0} \
    CONFIG.MAX_COLS {1920} \
    CONFIG.MAX_NR_PLANES {1} \
    CONFIG.MAX_ROWS {1080} \
    CONFIG.SAMPLES_PER_CLOCK {1} \
  ] $v_frmbuf_wr_cam


  # Create instance: v_frmbuf_wr_proc, and set properties
  set v_frmbuf_wr_proc [ create_bd_cell -type ip -vlnv xilinx.com:ip:v_frmbuf_wr:3.0 v_frmbuf_wr_proc ]
  set_property -dict [list \
    CONFIG.AXIMM_DATA_WIDTH {64} \
    CONFIG.C_M_AXI_MM_VIDEO_DATA_WIDTH {64} \
    CONFIG.HAS_BGR8 {1} \
    CONFIG.HAS_BGRX8 {0} \
    CONFIG.HAS_RGB8 {1} \
    CONFIG.HAS_RGBX8 {0} \
    CONFIG.HAS_UYVY8 {0} \
    CONFIG.HAS_YUYV8 {0} \
    CONFIG.HAS_Y_UV8 {0} \
    CONFIG.MAX_COLS {1920} \
    CONFIG.MAX_NR_PLANES {1} \
    CONFIG.MAX_ROWS {1080} \
    CONFIG.SAMPLES_PER_CLOCK {1} \
  ] $v_frmbuf_wr_proc


  # Create instance: v_mix, and set properties
  set v_mix [ create_bd_cell -type ip -vlnv xilinx.com:ip:v_mix:6.0 v_mix ]
  set_property -dict [list \
    CONFIG.LAYER1_UPSAMPLE {true} \
    CONFIG.LAYER1_VIDEO_FORMAT {13} \
    CONFIG.MAX_COLS {1920} \
    CONFIG.MAX_ROWS {1080} \
    CONFIG.NR_LAYERS {2} \
  ] $v_mix


  # Create instance: v_tpg, and set properties
  set v_tpg [ create_bd_cell -type ip -vlnv xilinx.com:ip:v_tpg:8.2 v_tpg ]
  set_property -dict [list \
    CONFIG.HAS_AXI4S_SLAVE {1} \
    CONFIG.HAS_AXI4_YUV422_YUV420 {0} \
    CONFIG.MAX_COLS {2048} \
    CONFIG.MAX_ROWS {1080} \
  ] $v_tpg


  # Create interface connections
  connect_bd_intf_net -intf_net Conn1 [get_bd_intf_pins s_axi_wr_cam] [get_bd_intf_pins v_frmbuf_wr_cam/s_axi_CTRL]
  connect_bd_intf_net -intf_net Conn2 [get_bd_intf_pins s_axi_wr_proc] [get_bd_intf_pins v_frmbuf_wr_proc/s_axi_CTRL]
  connect_bd_intf_net -intf_net Conn3 [get_bd_intf_pins s_axi_rd_cam] [get_bd_intf_pins v_frmbuf_rd_cam/s_axi_CTRL]
  connect_bd_intf_net -intf_net Conn5 [get_bd_intf_pins s_axi_csc_cam] [get_bd_intf_pins v_csc_cam/s_axi_ctrl]
  connect_bd_intf_net -intf_net Conn6 [get_bd_intf_pins s_axi_tpg] [get_bd_intf_pins v_tpg/s_axi_CTRL]
  connect_bd_intf_net -intf_net axi_interconnect_0_M00_AXI [get_bd_intf_pins M00_AXI] [get_bd_intf_pins axi_interconnect_video/M00_AXI]
  connect_bd_intf_net -intf_net axis_data_fifo_cam_M_AXIS [get_bd_intf_pins axis_data_fifo_cam/M_AXIS] [get_bd_intf_pins v_mix/s_axis_video]
  connect_bd_intf_net -intf_net axis_subset_converter_0_M_AXIS [get_bd_intf_pins axis_subset_converter_0/M_AXIS] [get_bd_intf_pins v_frmbuf_wr_cam/s_axis_video]
  connect_bd_intf_net -intf_net s_axi_mix_1 [get_bd_intf_pins s_axi_mix] [get_bd_intf_pins v_mix/s_axi_CTRL]
  connect_bd_intf_net -intf_net s_axis_cam_in_1 [get_bd_intf_pins s_axis_cam_in] [get_bd_intf_pins v_csc_cam/s_axis]
  connect_bd_intf_net -intf_net s_axis_vid_proc_1 [get_bd_intf_pins s_axis_vid_proc] [get_bd_intf_pins v_tpg/s_axis_video]
  connect_bd_intf_net -intf_net v_csc_cam_m_axis [get_bd_intf_pins axis_subset_converter_0/S_AXIS] [get_bd_intf_pins v_csc_cam/m_axis]
  connect_bd_intf_net -intf_net v_frmbuf_rd_cam_m_axi_mm_video [get_bd_intf_pins axi_interconnect_video/S02_AXI] [get_bd_intf_pins v_frmbuf_rd_cam/m_axi_mm_video]
  connect_bd_intf_net -intf_net v_frmbuf_rd_cam_m_axis_video [get_bd_intf_pins axis_data_fifo_cam/S_AXIS] [get_bd_intf_pins v_frmbuf_rd_cam/m_axis_video]
  connect_bd_intf_net -intf_net v_frmbuf_wr_cam_m_axi_mm_video [get_bd_intf_pins axi_interconnect_video/S00_AXI] [get_bd_intf_pins v_frmbuf_wr_cam/m_axi_mm_video]
  connect_bd_intf_net -intf_net v_frmbuf_wr_proc_m_axi_mm_video [get_bd_intf_pins axi_interconnect_video/S01_AXI] [get_bd_intf_pins v_frmbuf_wr_proc/m_axi_mm_video]
  connect_bd_intf_net -intf_net v_mix_0_m_axi_mm_video1 [get_bd_intf_pins axi_interconnect_video/S03_AXI] [get_bd_intf_pins v_mix/m_axi_mm_video1]
  connect_bd_intf_net -intf_net v_mix_m_axis_video [get_bd_intf_pins m_axis_cam_out] [get_bd_intf_pins v_mix/m_axis_video]
  connect_bd_intf_net -intf_net v_tpg_0_m_axis_video [get_bd_intf_pins v_frmbuf_wr_proc/s_axis_video] [get_bd_intf_pins v_tpg/m_axis_video]

  # Create port connections
  connect_bd_net -net ARESETN_1 [get_bd_pins INTERCONNECT_ARESETN] [get_bd_pins axi_interconnect_video/ARESETN]
  connect_bd_net -net Din_1 [get_bd_pins reset_in] [get_bd_pins module_reset/rst_in]
  connect_bd_net -net S00_ARESETN_1 [get_bd_pins S_ARESETN] [get_bd_pins axi_interconnect_video/M00_ARESETN] [get_bd_pins axi_interconnect_video/S00_ARESETN] [get_bd_pins axi_interconnect_video/S01_ARESETN] [get_bd_pins axi_interconnect_video/S02_ARESETN] [get_bd_pins axi_interconnect_video/S03_ARESETN] [get_bd_pins axis_data_fifo_cam/s_axis_aresetn] [get_bd_pins axis_subset_converter_0/aresetn]
  connect_bd_net -net ap_rst_cam_rd_Dout [get_bd_pins module_reset/rst_cam_rd] [get_bd_pins v_frmbuf_rd_cam/ap_rst_n]
  connect_bd_net -net clk_wiz_0_m_axi_aclk [get_bd_pins m_axi_aclk] [get_bd_pins axi_interconnect_video/ACLK] [get_bd_pins axi_interconnect_video/M00_ACLK] [get_bd_pins axi_interconnect_video/S00_ACLK] [get_bd_pins axi_interconnect_video/S01_ACLK] [get_bd_pins axi_interconnect_video/S02_ACLK] [get_bd_pins axi_interconnect_video/S03_ACLK] [get_bd_pins axis_data_fifo_cam/s_axis_aclk] [get_bd_pins axis_subset_converter_0/aclk] [get_bd_pins v_csc_cam/aclk] [get_bd_pins v_frmbuf_rd_cam/ap_clk] [get_bd_pins v_frmbuf_wr_cam/ap_clk] [get_bd_pins v_frmbuf_wr_proc/ap_clk] [get_bd_pins v_mix/ap_clk] [get_bd_pins v_tpg/ap_clk]
  connect_bd_net -net module_reset_Dout [get_bd_pins module_reset/rst_csc] [get_bd_pins v_csc_cam/aresetn]
  connect_bd_net -net module_reset_Dout1 [get_bd_pins module_reset/rst_tpg] [get_bd_pins v_tpg/ap_rst_n]
  connect_bd_net -net module_reset_Dout2 [get_bd_pins module_reset/rst_proc_wr] [get_bd_pins v_frmbuf_wr_proc/ap_rst_n]
  connect_bd_net -net module_reset_Dout6 [get_bd_pins module_reset/rst_cam_wr] [get_bd_pins v_frmbuf_wr_cam/ap_rst_n]
  connect_bd_net -net module_reset_rst_mix [get_bd_pins module_reset/rst_mix] [get_bd_pins v_mix/ap_rst_n]
  connect_bd_net -net v_frmbuf_rd_cam_interrupt [get_bd_pins rd_cam_intr] [get_bd_pins v_frmbuf_rd_cam/interrupt]
  connect_bd_net -net v_frmbuf_wr_cam_interrupt [get_bd_pins wr_cam_intr] [get_bd_pins v_frmbuf_wr_cam/interrupt]
  connect_bd_net -net v_frmbuf_wr_proc_interrupt [get_bd_pins wr_proc_intr] [get_bd_pins v_frmbuf_wr_proc/interrupt]
  connect_bd_net -net v_mix_0_interrupt [get_bd_pins mix_intr] [get_bd_pins v_mix/interrupt]
  connect_bd_net -net v_tpg_0_interrupt [get_bd_pins tpg_intr] [get_bd_pins v_tpg/interrupt]
  connect_bd_net -net xlconstant_0_dout [get_bd_pins const_low/dout] [get_bd_pins v_tpg/fid_in]

  # Restore current instance
  current_bd_instance $oldCurInst
}

# Hierarchical cell: Peripheral
proc create_hier_cell_Peripheral { parentCell nameHier } {

  variable script_folder

  if { $parentCell eq "" || $nameHier eq "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2092 -severity "ERROR" "create_hier_cell_Peripheral() - Empty argument(s)!"}
     return
  }

  # Get object for parentCell
  set parentObj [get_bd_cells $parentCell]
  if { $parentObj == "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2090 -severity "ERROR" "Unable to find parent cell <$parentCell>!"}
     return
  }

  # Make sure parentObj is hier blk
  set parentType [get_property TYPE $parentObj]
  if { $parentType ne "hier" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2091 -severity "ERROR" "Parent <$parentObj> has TYPE = <$parentType>. Expected to be <hier>."}
     return
  }

  # Save current instance; Restore later
  set oldCurInst [current_bd_instance .]

  # Set parent object as current
  current_bd_instance $parentObj

  # Create cell and set as current instance
  set hier_obj [create_bd_cell -type hier $nameHier]
  current_bd_instance $hier_obj

  # Create interface pins
  create_bd_intf_pin -mode Master -vlnv xilinx.com:interface:gpio_rtl:1.0 PMOD_A

  create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S_AXI1

  create_bd_intf_pin -mode Slave -vlnv xilinx.com:interface:aximm_rtl:1.0 S_AXI_MEM


  # Create pins
  create_bd_pin -dir O -from 31 -to 0 mem_a_0
  create_bd_pin -dir O -from 0 -to 0 mem_cen_0
  create_bd_pin -dir I -from 31 -to 0 mem_dq_i_0
  create_bd_pin -dir O -from 31 -to 0 mem_dq_o_0
  create_bd_pin -dir O -from 0 -to 0 mem_oen_0
  create_bd_pin -dir O mem_wen_0
  create_bd_pin -dir O -type intr pmod_intr
  create_bd_pin -dir I -type clk reg_aclk
  create_bd_pin -dir I -type rst s_axi_aresetn

  # Create instance: AXI_PMOD, and set properties
  set AXI_PMOD [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 AXI_PMOD ]
  set_property -dict [list \
    CONFIG.C_GPIO_WIDTH {8} \
    CONFIG.C_INTERRUPT_PRESENT {1} \
    CONFIG.C_IS_DUAL {0} \
  ] $AXI_PMOD


  # Create instance: axi_emc_0, and set properties
  set axi_emc_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_emc:3.0 axi_emc_0 ]
  set_property -dict [list \
    CONFIG.C_INCLUDE_DATAWIDTH_MATCHING_0 {0} \
    CONFIG.C_MAX_MEM_WIDTH {32} \
    CONFIG.C_MEM0_WIDTH {32} \
  ] $axi_emc_0


  # Create interface connections
  connect_bd_intf_net -intf_net Conn3 [get_bd_intf_pins S_AXI_MEM] [get_bd_intf_pins axi_emc_0/S_AXI_MEM]
  connect_bd_intf_net -intf_net axi_gpio_0_GPIO [get_bd_intf_pins PMOD_A] [get_bd_intf_pins AXI_PMOD/GPIO]
  connect_bd_intf_net -intf_net axi_interconnect_reg_M00_AXI [get_bd_intf_pins S_AXI1] [get_bd_intf_pins AXI_PMOD/S_AXI]

  # Create port connections
  connect_bd_net -net AXI_PMOD_ip2intc_irpt [get_bd_pins pmod_intr] [get_bd_pins AXI_PMOD/ip2intc_irpt]
  connect_bd_net -net axi_emc_0_mem_a [get_bd_pins mem_a_0] [get_bd_pins axi_emc_0/mem_a]
  connect_bd_net -net axi_emc_0_mem_cen [get_bd_pins mem_cen_0] [get_bd_pins axi_emc_0/mem_cen]
  connect_bd_net -net axi_emc_0_mem_dq_o [get_bd_pins mem_dq_o_0] [get_bd_pins axi_emc_0/mem_dq_o]
  connect_bd_net -net axi_emc_0_mem_oen [get_bd_pins mem_oen_0] [get_bd_pins axi_emc_0/mem_oen]
  connect_bd_net -net axi_emc_0_mem_wen [get_bd_pins mem_wen_0] [get_bd_pins axi_emc_0/mem_wen]
  connect_bd_net -net clk_wiz_0_clk_reg [get_bd_pins reg_aclk] [get_bd_pins AXI_PMOD/s_axi_aclk] [get_bd_pins axi_emc_0/rdclk] [get_bd_pins axi_emc_0/s_axi_aclk]
  connect_bd_net -net mem_dq_i_0_1 [get_bd_pins mem_dq_i_0] [get_bd_pins axi_emc_0/mem_dq_i]
  connect_bd_net -net proc_sys_reset_reg_peripheral_aresetn [get_bd_pins s_axi_aresetn] [get_bd_pins AXI_PMOD/s_axi_aresetn] [get_bd_pins axi_emc_0/s_axi_aresetn]

  # Restore current instance
  current_bd_instance $oldCurInst
}

# Hierarchical cell: Clk_n_Rst
proc create_hier_cell_Clk_n_Rst { parentCell nameHier } {

  variable script_folder

  if { $parentCell eq "" || $nameHier eq "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2092 -severity "ERROR" "create_hier_cell_Clk_n_Rst() - Empty argument(s)!"}
     return
  }

  # Get object for parentCell
  set parentObj [get_bd_cells $parentCell]
  if { $parentObj == "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2090 -severity "ERROR" "Unable to find parent cell <$parentCell>!"}
     return
  }

  # Make sure parentObj is hier blk
  set parentType [get_property TYPE $parentObj]
  if { $parentType ne "hier" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2091 -severity "ERROR" "Parent <$parentObj> has TYPE = <$parentType>. Expected to be <hier>."}
     return
  }

  # Save current instance; Restore later
  set oldCurInst [current_bd_instance .]

  # Set parent object as current
  current_bd_instance $parentObj

  # Create cell and set as current instance
  set hier_obj [create_bd_cell -type hier $nameHier]
  current_bd_instance $hier_obj

  # Create interface pins

  # Create pins
  create_bd_pin -dir O -from 0 -to 0 -type rst axi_interconnect_aresetn
  create_bd_pin -dir O -type clk clk_cam_mclk
  create_bd_pin -dir I -type clk clk_in
  create_bd_pin -dir O -from 0 -to 0 -type clk dpu_2x_aclk
  create_bd_pin -dir O -from 0 -to 0 -type rst dpu_2x_aresetn
  create_bd_pin -dir O -from 0 -to 0 -type clk dpu_aclk
  create_bd_pin -dir O -from 0 -to 0 -type rst dpu_aresetn
  create_bd_pin -dir I -type rst ext_resetn
  create_bd_pin -dir O -type clk img_aclk
  create_bd_pin -dir O -type clk m_axi_aclk
  create_bd_pin -dir O -from 0 -to 0 -type rst m_axi_aresetn
  create_bd_pin -dir O -type clk reg_aclk
  create_bd_pin -dir O -from 0 -to 0 -type rst reg_aresetn
  create_bd_pin -dir O -from 0 -to 0 -type rst reg_interconnect_aresetn1

  # Create instance: clk_wiz_cam, and set properties
  set clk_wiz_cam [ create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_cam ]
  set_property -dict [list \
    CONFIG.CLKOUT1_JITTER {171.290} \
    CONFIG.CLKOUT1_PHASE_ERROR {97.646} \
    CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {27.000} \
    CONFIG.CLK_OUT1_PORT {clk_cam_mclk} \
    CONFIG.MMCM_CLKFBOUT_MULT_F {10.125} \
    CONFIG.MMCM_CLKOUT0_DIVIDE_F {37.500} \
    CONFIG.RESET_PORT {resetn} \
    CONFIG.RESET_TYPE {ACTIVE_LOW} \
  ] $clk_wiz_cam


  # Create instance: clk_wiz_dpu, and set properties
  set clk_wiz_dpu [ create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_dpu ]
  set_property -dict [list \
    CONFIG.CLKOUT1_JITTER {260.483} \
    CONFIG.CLKOUT1_PHASE_ERROR {301.056} \
    CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {70.000} \
    CONFIG.CLKOUT2_JITTER {236.030} \
    CONFIG.CLKOUT2_PHASE_ERROR {301.056} \
    CONFIG.CLKOUT2_REQUESTED_OUT_FREQ {140.000} \
    CONFIG.CLKOUT2_USED {true} \
    CONFIG.CLK_OUT1_PORT {dpu_aclk} \
    CONFIG.CLK_OUT2_PORT {dpu_2x_aclk} \
    CONFIG.MMCM_CLKFBOUT_MULT_F {49.000} \
    CONFIG.MMCM_CLKOUT0_DIVIDE_F {14.000} \
    CONFIG.MMCM_CLKOUT1_DIVIDE {7} \
    CONFIG.MMCM_DIVCLK_DIVIDE {5} \
    CONFIG.NUM_OUT_CLKS {2} \
    CONFIG.RESET_PORT {resetn} \
    CONFIG.RESET_TYPE {ACTIVE_LOW} \
  ] $clk_wiz_dpu


  # Create instance: clk_wiz_sys, and set properties
  set clk_wiz_sys [ create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_sys ]
  set_property -dict [list \
    CONFIG.CLKOUT1_JITTER {165.726} \
    CONFIG.CLKOUT1_PHASE_ERROR {98.575} \
    CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {33.33333} \
    CONFIG.CLKOUT2_JITTER {151.636} \
    CONFIG.CLKOUT2_PHASE_ERROR {98.575} \
    CONFIG.CLKOUT2_REQUESTED_OUT_FREQ {50.000} \
    CONFIG.CLKOUT2_USED {true} \
    CONFIG.CLKOUT3_JITTER {130.958} \
    CONFIG.CLKOUT3_PHASE_ERROR {98.575} \
    CONFIG.CLKOUT3_REQUESTED_OUT_FREQ {100.000} \
    CONFIG.CLKOUT3_USED {true} \
    CONFIG.CLKOUT4_JITTER {137.681} \
    CONFIG.CLKOUT4_PHASE_ERROR {105.461} \
    CONFIG.CLKOUT4_USED {false} \
    CONFIG.CLKOUT5_JITTER {137.681} \
    CONFIG.CLKOUT5_PHASE_ERROR {105.461} \
    CONFIG.CLKOUT5_REQUESTED_OUT_FREQ {100.000} \
    CONFIG.CLKOUT5_USED {false} \
    CONFIG.CLK_OUT1_PORT {clk_img} \
    CONFIG.CLK_OUT2_PORT {clk_reg} \
    CONFIG.CLK_OUT3_PORT {m_axi_aclk} \
    CONFIG.CLK_OUT4_PORT {clk_out4} \
    CONFIG.CLK_OUT5_PORT {clk_out5} \
    CONFIG.MMCM_CLKFBOUT_MULT_F {10.000} \
    CONFIG.MMCM_CLKOUT0_DIVIDE_F {30.000} \
    CONFIG.MMCM_CLKOUT1_DIVIDE {20} \
    CONFIG.MMCM_CLKOUT2_DIVIDE {10} \
    CONFIG.MMCM_CLKOUT3_DIVIDE {1} \
    CONFIG.MMCM_CLKOUT4_DIVIDE {1} \
    CONFIG.MMCM_DIVCLK_DIVIDE {1} \
    CONFIG.NUM_OUT_CLKS {3} \
    CONFIG.RESET_PORT {resetn} \
    CONFIG.RESET_TYPE {ACTIVE_LOW} \
  ] $clk_wiz_sys


  # Create instance: proc_sys_reset_axi, and set properties
  set proc_sys_reset_axi [ create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_axi ]

  # Create instance: proc_sys_reset_dpu, and set properties
  set proc_sys_reset_dpu [ create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_dpu ]

  # Create instance: proc_sys_reset_dpu_2x, and set properties
  set proc_sys_reset_dpu_2x [ create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_dpu_2x ]

  # Create instance: proc_sys_reset_reg, and set properties
  set proc_sys_reset_reg [ create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_reg ]

  # Create port connections
  connect_bd_net -net ARESETN_1 [get_bd_pins axi_interconnect_aresetn] [get_bd_pins proc_sys_reset_axi/interconnect_aresetn]
  connect_bd_net -net clk_wiz_0_clk_img [get_bd_pins img_aclk] [get_bd_pins clk_wiz_sys/clk_img]
  connect_bd_net -net clk_wiz_0_clk_reg [get_bd_pins reg_aclk] [get_bd_pins clk_wiz_sys/clk_reg] [get_bd_pins proc_sys_reset_reg/slowest_sync_clk]
  connect_bd_net -net clk_wiz_0_locked [get_bd_pins clk_wiz_sys/locked] [get_bd_pins proc_sys_reset_axi/dcm_locked] [get_bd_pins proc_sys_reset_reg/dcm_locked]
  connect_bd_net -net clk_wiz_0_m_axi_aclk [get_bd_pins m_axi_aclk] [get_bd_pins clk_wiz_sys/m_axi_aclk] [get_bd_pins proc_sys_reset_axi/slowest_sync_clk]
  connect_bd_net -net clk_wiz_1_dpu_2x_aclk [get_bd_pins dpu_aclk] [get_bd_pins clk_wiz_dpu/dpu_aclk] [get_bd_pins proc_sys_reset_dpu/slowest_sync_clk]
  connect_bd_net -net clk_wiz_1_dpu_aclk [get_bd_pins dpu_2x_aclk] [get_bd_pins clk_wiz_dpu/dpu_2x_aclk] [get_bd_pins proc_sys_reset_dpu_2x/slowest_sync_clk]
  connect_bd_net -net clk_wiz_1_locked [get_bd_pins clk_wiz_dpu/locked] [get_bd_pins proc_sys_reset_dpu/dcm_locked] [get_bd_pins proc_sys_reset_dpu_2x/dcm_locked]
  connect_bd_net -net clk_wiz_cam_clk_cam_mclk [get_bd_pins clk_cam_mclk] [get_bd_pins clk_wiz_cam/clk_cam_mclk]
  connect_bd_net -net proc_sys_reset_axi_peripheral_aresetn [get_bd_pins m_axi_aresetn] [get_bd_pins proc_sys_reset_axi/peripheral_aresetn]
  connect_bd_net -net proc_sys_reset_dpu_2x_peripheral_aresetn [get_bd_pins dpu_2x_aresetn] [get_bd_pins proc_sys_reset_dpu_2x/peripheral_aresetn]
  connect_bd_net -net proc_sys_reset_dpu_peripheral_aresetn [get_bd_pins dpu_aresetn] [get_bd_pins proc_sys_reset_dpu/peripheral_aresetn]
  connect_bd_net -net proc_sys_reset_reg_interconnect_aresetn [get_bd_pins reg_interconnect_aresetn1] [get_bd_pins proc_sys_reset_reg/interconnect_aresetn]
  connect_bd_net -net proc_sys_reset_reg_peripheral_aresetn [get_bd_pins reg_aresetn] [get_bd_pins proc_sys_reset_reg/peripheral_aresetn]
  connect_bd_net -net processing_system7_0_FCLK_CLK0 [get_bd_pins clk_in] [get_bd_pins clk_wiz_cam/clk_in1] [get_bd_pins clk_wiz_dpu/clk_in1] [get_bd_pins clk_wiz_sys/clk_in1]
  connect_bd_net -net processing_system7_0_FCLK_RESET0_N [get_bd_pins ext_resetn] [get_bd_pins clk_wiz_cam/resetn] [get_bd_pins clk_wiz_dpu/resetn] [get_bd_pins clk_wiz_sys/resetn] [get_bd_pins proc_sys_reset_axi/ext_reset_in] [get_bd_pins proc_sys_reset_dpu/ext_reset_in] [get_bd_pins proc_sys_reset_dpu_2x/ext_reset_in] [get_bd_pins proc_sys_reset_reg/ext_reset_in]

  # Restore current instance
  current_bd_instance $oldCurInst
}


# Procedure to create entire design; Provide argument to make
# procedure reusable. If parentCell is "", will use root.
proc create_root_design { parentCell } {

  variable script_folder
  variable design_name

  if { $parentCell eq "" } {
     set parentCell [get_bd_cells /]
  }

  # Get object for parentCell
  set parentObj [get_bd_cells $parentCell]
  if { $parentObj == "" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2090 -severity "ERROR" "Unable to find parent cell <$parentCell>!"}
     return
  }

  # Make sure parentObj is hier blk
  set parentType [get_property TYPE $parentObj]
  if { $parentType ne "hier" } {
     catch {common::send_gid_msg -ssname BD::TCL -id 2091 -severity "ERROR" "Parent <$parentObj> has TYPE = <$parentType>. Expected to be <hier>."}
     return
  }

  # Save current instance; Restore later
  set oldCurInst [current_bd_instance .]

  # Set parent object as current
  current_bd_instance $parentObj


  # Create interface ports
  set CAM_I2C [ create_bd_intf_port -mode Master -vlnv xilinx.com:interface:iic_rtl:1.0 CAM_I2C ]

  set DDR_0 [ create_bd_intf_port -mode Master -vlnv xilinx.com:interface:ddrx_rtl:1.0 DDR_0 ]

  set FIXED_IO_0 [ create_bd_intf_port -mode Master -vlnv xilinx.com:display_processing_system7:fixedio_rtl:1.0 FIXED_IO_0 ]

  set PMOD_A [ create_bd_intf_port -mode Master -vlnv xilinx.com:interface:gpio_rtl:1.0 PMOD_A ]

  set Touch_I2C [ create_bd_intf_port -mode Master -vlnv xilinx.com:interface:iic_rtl:1.0 Touch_I2C ]

  set m_axis_cam_out [ create_bd_intf_port -mode Master -vlnv xilinx.com:interface:axis_rtl:1.0 m_axis_cam_out ]
  set_property -dict [ list \
   CONFIG.FREQ_HZ {100000000} \
   ] $m_axis_cam_out

  set s_axis_cam_in [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 s_axis_cam_in ]
  set_property -dict [ list \
   CONFIG.FREQ_HZ {100000000} \
   CONFIG.HAS_TKEEP {1} \
   CONFIG.HAS_TLAST {1} \
   CONFIG.HAS_TREADY {1} \
   CONFIG.HAS_TSTRB {1} \
   CONFIG.LAYERED_METADATA {undef} \
   CONFIG.TDATA_NUM_BYTES {3} \
   CONFIG.TDEST_WIDTH {1} \
   CONFIG.TID_WIDTH {1} \
   CONFIG.TUSER_WIDTH {1} \
   ] $s_axis_cam_in

  set s_axis_vid_proc [ create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 s_axis_vid_proc ]
  set_property -dict [ list \
   CONFIG.FREQ_HZ {100000000} \
   CONFIG.HAS_TKEEP {1} \
   CONFIG.HAS_TLAST {1} \
   CONFIG.HAS_TREADY {1} \
   CONFIG.HAS_TSTRB {1} \
   CONFIG.LAYERED_METADATA {undef} \
   CONFIG.TDATA_NUM_BYTES {3} \
   CONFIG.TDEST_WIDTH {1} \
   CONFIG.TID_WIDTH {1} \
   CONFIG.TUSER_WIDTH {1} \
   ] $s_axis_vid_proc


  # Create ports
  set Touch_Intr [ create_bd_port -dir IO Touch_Intr ]
  set clk_cam_mclk [ create_bd_port -dir O -type clk clk_cam_mclk ]
  set_property -dict [ list \
   CONFIG.FREQ_HZ {27000000} \
 ] $clk_cam_mclk
  set ext_irq_in [ create_bd_port -dir I -from 0 -to 0 ext_irq_in ]
  set img_aclk [ create_bd_port -dir O -type clk img_aclk ]
  set_property -dict [ list \
   CONFIG.FREQ_HZ {33333333} \
 ] $img_aclk
  set m_axi_aclk [ create_bd_port -dir O -type clk m_axi_aclk ]
  set_property -dict [ list \
   CONFIG.ASSOCIATED_BUSIF {m_axis_cam_out:s_axis_vid_proc:s_axis_cam_in} \
   CONFIG.FREQ_HZ {100000000} \
 ] $m_axi_aclk
  set m_axi_aresetn [ create_bd_port -dir O -from 0 -to 0 -type rst m_axi_aresetn ]
  set mem_a [ create_bd_port -dir O -from 31 -to 0 mem_a ]
  set mem_cen [ create_bd_port -dir O -from 0 -to 0 mem_cen ]
  set mem_dq_i [ create_bd_port -dir I -from 31 -to 0 mem_dq_i ]
  set mem_dq_o [ create_bd_port -dir O -from 31 -to 0 mem_dq_o ]
  set mem_oen [ create_bd_port -dir O -from 0 -to 0 mem_oen ]
  set mem_wen [ create_bd_port -dir O mem_wen ]
  set reg_aclk [ create_bd_port -dir O -type clk reg_aclk ]
  set_property -dict [ list \
   CONFIG.FREQ_HZ {50000000} \
 ] $reg_aclk
  set reg_aresetn [ create_bd_port -dir O -from 0 -to 0 reg_aresetn ]

  # Create instance: Clk_n_Rst
  create_hier_cell_Clk_n_Rst [current_bd_instance .] Clk_n_Rst

  # Create instance: Peripheral
  create_hier_cell_Peripheral [current_bd_instance .] Peripheral

  # Create instance: Touch_Intr_ctrl_0, and set properties
  set Touch_Intr_ctrl_0 [ create_bd_cell -type ip -vlnv xilinx.com:user:Touch_Intr_ctrl:1.0 Touch_Intr_ctrl_0 ]

  # Create instance: VideoPipeline
  create_hier_cell_VideoPipeline [current_bd_instance .] VideoPipeline

  # Create instance: axi_interconnect_ap_ctrl, and set properties
  set axi_interconnect_ap_ctrl [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_ap_ctrl ]
  set_property -dict [list \
    CONFIG.M00_HAS_REGSLICE {0} \
    CONFIG.M01_HAS_REGSLICE {0} \
    CONFIG.M02_HAS_REGSLICE {0} \
    CONFIG.M03_HAS_REGSLICE {0} \
    CONFIG.M04_HAS_REGSLICE {0} \
    CONFIG.M05_HAS_REGSLICE {0} \
    CONFIG.NUM_MI {6} \
    CONFIG.S00_HAS_REGSLICE {3} \
  ] $axi_interconnect_ap_ctrl


  # Create instance: axi_interconnect_reg, and set properties
  set axi_interconnect_reg [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_reg ]
  set_property -dict [list \
    CONFIG.M00_HAS_REGSLICE {0} \
    CONFIG.M01_HAS_REGSLICE {0} \
    CONFIG.M02_HAS_REGSLICE {0} \
    CONFIG.M03_HAS_REGSLICE {0} \
    CONFIG.M04_HAS_REGSLICE {0} \
    CONFIG.NUM_MI {3} \
    CONFIG.S00_HAS_REGSLICE {3} \
  ] $axi_interconnect_reg


  # Create instance: processing_system7_0, and set properties
  set processing_system7_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0 ]
  set_property -dict [list \
    CONFIG.PCW_ACT_APU_PERIPHERAL_FREQMHZ {666.666687} \
    CONFIG.PCW_ACT_CAN_PERIPHERAL_FREQMHZ {10.000000} \
    CONFIG.PCW_ACT_DCI_PERIPHERAL_FREQMHZ {10.158730} \
    CONFIG.PCW_ACT_ENET0_PERIPHERAL_FREQMHZ {125.000000} \
    CONFIG.PCW_ACT_ENET1_PERIPHERAL_FREQMHZ {10.000000} \
    CONFIG.PCW_ACT_FPGA0_PERIPHERAL_FREQMHZ {100.000000} \
    CONFIG.PCW_ACT_FPGA1_PERIPHERAL_FREQMHZ {10.000000} \
    CONFIG.PCW_ACT_FPGA2_PERIPHERAL_FREQMHZ {10.000000} \
    CONFIG.PCW_ACT_FPGA3_PERIPHERAL_FREQMHZ {10.000000} \
    CONFIG.PCW_ACT_PCAP_PERIPHERAL_FREQMHZ {200.000000} \
    CONFIG.PCW_ACT_QSPI_PERIPHERAL_FREQMHZ {200.000000} \
    CONFIG.PCW_ACT_SDIO_PERIPHERAL_FREQMHZ {50.000000} \
    CONFIG.PCW_ACT_SMC_PERIPHERAL_FREQMHZ {10.000000} \
    CONFIG.PCW_ACT_SPI_PERIPHERAL_FREQMHZ {10.000000} \
    CONFIG.PCW_ACT_TPIU_PERIPHERAL_FREQMHZ {200.000000} \
    CONFIG.PCW_ACT_TTC0_CLK0_PERIPHERAL_FREQMHZ {111.111115} \
    CONFIG.PCW_ACT_TTC0_CLK1_PERIPHERAL_FREQMHZ {111.111115} \
    CONFIG.PCW_ACT_TTC0_CLK2_PERIPHERAL_FREQMHZ {111.111115} \
    CONFIG.PCW_ACT_TTC1_CLK0_PERIPHERAL_FREQMHZ {111.111115} \
    CONFIG.PCW_ACT_TTC1_CLK1_PERIPHERAL_FREQMHZ {111.111115} \
    CONFIG.PCW_ACT_TTC1_CLK2_PERIPHERAL_FREQMHZ {111.111115} \
    CONFIG.PCW_ACT_UART_PERIPHERAL_FREQMHZ {50.000000} \
    CONFIG.PCW_ACT_WDT_PERIPHERAL_FREQMHZ {111.111115} \
    CONFIG.PCW_APU_PERIPHERAL_FREQMHZ {666.666667} \
    CONFIG.PCW_CLK0_FREQ {100000000} \
    CONFIG.PCW_CLK1_FREQ {10000000} \
    CONFIG.PCW_CLK2_FREQ {10000000} \
    CONFIG.PCW_CLK3_FREQ {10000000} \
    CONFIG.PCW_DDR_RAM_HIGHADDR {0x1FFFFFFF} \
    CONFIG.PCW_ENET0_ENET0_IO {MIO 16 .. 27} \
    CONFIG.PCW_ENET0_GRP_MDIO_ENABLE {1} \
    CONFIG.PCW_ENET0_GRP_MDIO_IO {MIO 52 .. 53} \
    CONFIG.PCW_ENET0_PERIPHERAL_ENABLE {1} \
    CONFIG.PCW_ENET0_PERIPHERAL_FREQMHZ {1000 Mbps} \
    CONFIG.PCW_ENET0_RESET_ENABLE {0} \
    CONFIG.PCW_ENET_RESET_ENABLE {1} \
    CONFIG.PCW_ENET_RESET_SELECT {Share reset pin} \
    CONFIG.PCW_EN_CLK1_PORT {0} \
    CONFIG.PCW_EN_EMIO_GPIO {1} \
    CONFIG.PCW_EN_EMIO_I2C0 {1} \
    CONFIG.PCW_EN_EMIO_I2C1 {1} \
    CONFIG.PCW_EN_EMIO_TTC0 {0} \
    CONFIG.PCW_EN_ENET0 {1} \
    CONFIG.PCW_EN_GPIO {1} \
    CONFIG.PCW_EN_I2C0 {1} \
    CONFIG.PCW_EN_I2C1 {1} \
    CONFIG.PCW_EN_QSPI {1} \
    CONFIG.PCW_EN_SDIO0 {1} \
    CONFIG.PCW_EN_TTC0 {0} \
    CONFIG.PCW_EN_UART1 {1} \
    CONFIG.PCW_EN_USB0 {0} \
    CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100.000000} \
    CONFIG.PCW_FPGA1_PERIPHERAL_FREQMHZ {100.000000} \
    CONFIG.PCW_FPGA2_PERIPHERAL_FREQMHZ {50} \
    CONFIG.PCW_FPGA_FCLK0_ENABLE {1} \
    CONFIG.PCW_GPIO_EMIO_GPIO_ENABLE {1} \
    CONFIG.PCW_GPIO_EMIO_GPIO_IO {6} \
    CONFIG.PCW_GPIO_EMIO_GPIO_WIDTH {6} \
    CONFIG.PCW_GPIO_MIO_GPIO_ENABLE {1} \
    CONFIG.PCW_GPIO_MIO_GPIO_IO {MIO} \
    CONFIG.PCW_I2C0_I2C0_IO {EMIO} \
    CONFIG.PCW_I2C0_PERIPHERAL_ENABLE {1} \
    CONFIG.PCW_I2C0_RESET_ENABLE {0} \
    CONFIG.PCW_I2C1_I2C1_IO {EMIO} \
    CONFIG.PCW_I2C1_PERIPHERAL_ENABLE {1} \
    CONFIG.PCW_I2C_PERIPHERAL_FREQMHZ {111.111115} \
    CONFIG.PCW_I2C_RESET_ENABLE {1} \
    CONFIG.PCW_I2C_RESET_SELECT {Share reset pin} \
    CONFIG.PCW_IRQ_F2P_INTR {1} \
    CONFIG.PCW_MIO_0_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_0_PULLUP {disabled} \
    CONFIG.PCW_MIO_0_SLEW {slow} \
    CONFIG.PCW_MIO_10_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_10_PULLUP {disabled} \
    CONFIG.PCW_MIO_10_SLEW {slow} \
    CONFIG.PCW_MIO_11_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_11_PULLUP {disabled} \
    CONFIG.PCW_MIO_11_SLEW {slow} \
    CONFIG.PCW_MIO_12_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_12_PULLUP {disabled} \
    CONFIG.PCW_MIO_12_SLEW {slow} \
    CONFIG.PCW_MIO_13_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_13_PULLUP {disabled} \
    CONFIG.PCW_MIO_13_SLEW {slow} \
    CONFIG.PCW_MIO_14_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_14_PULLUP {disabled} \
    CONFIG.PCW_MIO_14_SLEW {slow} \
    CONFIG.PCW_MIO_15_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_15_PULLUP {disabled} \
    CONFIG.PCW_MIO_15_SLEW {slow} \
    CONFIG.PCW_MIO_16_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_16_PULLUP {disabled} \
    CONFIG.PCW_MIO_16_SLEW {fast} \
    CONFIG.PCW_MIO_17_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_17_PULLUP {disabled} \
    CONFIG.PCW_MIO_17_SLEW {fast} \
    CONFIG.PCW_MIO_18_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_18_PULLUP {disabled} \
    CONFIG.PCW_MIO_18_SLEW {fast} \
    CONFIG.PCW_MIO_19_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_19_PULLUP {disabled} \
    CONFIG.PCW_MIO_19_SLEW {fast} \
    CONFIG.PCW_MIO_1_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_1_PULLUP {disabled} \
    CONFIG.PCW_MIO_1_SLEW {fast} \
    CONFIG.PCW_MIO_20_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_20_PULLUP {disabled} \
    CONFIG.PCW_MIO_20_SLEW {fast} \
    CONFIG.PCW_MIO_21_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_21_PULLUP {disabled} \
    CONFIG.PCW_MIO_21_SLEW {fast} \
    CONFIG.PCW_MIO_22_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_22_PULLUP {disabled} \
    CONFIG.PCW_MIO_22_SLEW {fast} \
    CONFIG.PCW_MIO_23_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_23_PULLUP {disabled} \
    CONFIG.PCW_MIO_23_SLEW {fast} \
    CONFIG.PCW_MIO_24_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_24_PULLUP {disabled} \
    CONFIG.PCW_MIO_24_SLEW {fast} \
    CONFIG.PCW_MIO_25_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_25_PULLUP {disabled} \
    CONFIG.PCW_MIO_25_SLEW {fast} \
    CONFIG.PCW_MIO_26_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_26_PULLUP {disabled} \
    CONFIG.PCW_MIO_26_SLEW {fast} \
    CONFIG.PCW_MIO_27_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_27_PULLUP {disabled} \
    CONFIG.PCW_MIO_27_SLEW {fast} \
    CONFIG.PCW_MIO_28_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_28_PULLUP {disabled} \
    CONFIG.PCW_MIO_28_SLEW {fast} \
    CONFIG.PCW_MIO_29_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_29_PULLUP {disabled} \
    CONFIG.PCW_MIO_29_SLEW {fast} \
    CONFIG.PCW_MIO_2_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_2_SLEW {fast} \
    CONFIG.PCW_MIO_30_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_30_PULLUP {disabled} \
    CONFIG.PCW_MIO_30_SLEW {fast} \
    CONFIG.PCW_MIO_31_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_31_PULLUP {disabled} \
    CONFIG.PCW_MIO_31_SLEW {fast} \
    CONFIG.PCW_MIO_32_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_32_PULLUP {disabled} \
    CONFIG.PCW_MIO_32_SLEW {fast} \
    CONFIG.PCW_MIO_33_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_33_PULLUP {disabled} \
    CONFIG.PCW_MIO_33_SLEW {fast} \
    CONFIG.PCW_MIO_34_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_34_PULLUP {disabled} \
    CONFIG.PCW_MIO_34_SLEW {fast} \
    CONFIG.PCW_MIO_35_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_35_PULLUP {disabled} \
    CONFIG.PCW_MIO_35_SLEW {fast} \
    CONFIG.PCW_MIO_36_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_36_PULLUP {disabled} \
    CONFIG.PCW_MIO_36_SLEW {fast} \
    CONFIG.PCW_MIO_37_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_37_PULLUP {disabled} \
    CONFIG.PCW_MIO_37_SLEW {fast} \
    CONFIG.PCW_MIO_38_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_38_PULLUP {disabled} \
    CONFIG.PCW_MIO_38_SLEW {fast} \
    CONFIG.PCW_MIO_39_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_39_PULLUP {disabled} \
    CONFIG.PCW_MIO_39_SLEW {fast} \
    CONFIG.PCW_MIO_3_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_3_SLEW {fast} \
    CONFIG.PCW_MIO_40_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_40_PULLUP {disabled} \
    CONFIG.PCW_MIO_40_SLEW {fast} \
    CONFIG.PCW_MIO_41_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_41_PULLUP {disabled} \
    CONFIG.PCW_MIO_41_SLEW {fast} \
    CONFIG.PCW_MIO_42_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_42_PULLUP {disabled} \
    CONFIG.PCW_MIO_42_SLEW {fast} \
    CONFIG.PCW_MIO_43_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_43_PULLUP {disabled} \
    CONFIG.PCW_MIO_43_SLEW {fast} \
    CONFIG.PCW_MIO_44_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_44_PULLUP {disabled} \
    CONFIG.PCW_MIO_44_SLEW {fast} \
    CONFIG.PCW_MIO_45_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_45_PULLUP {disabled} \
    CONFIG.PCW_MIO_45_SLEW {fast} \
    CONFIG.PCW_MIO_46_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_46_PULLUP {disabled} \
    CONFIG.PCW_MIO_46_SLEW {slow} \
    CONFIG.PCW_MIO_47_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_47_PULLUP {disabled} \
    CONFIG.PCW_MIO_47_SLEW {slow} \
    CONFIG.PCW_MIO_48_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_48_PULLUP {disabled} \
    CONFIG.PCW_MIO_48_SLEW {slow} \
    CONFIG.PCW_MIO_49_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_49_PULLUP {disabled} \
    CONFIG.PCW_MIO_49_SLEW {slow} \
    CONFIG.PCW_MIO_4_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_4_SLEW {fast} \
    CONFIG.PCW_MIO_50_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_50_PULLUP {disabled} \
    CONFIG.PCW_MIO_50_SLEW {slow} \
    CONFIG.PCW_MIO_51_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_51_PULLUP {disabled} \
    CONFIG.PCW_MIO_51_SLEW {slow} \
    CONFIG.PCW_MIO_52_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_52_PULLUP {disabled} \
    CONFIG.PCW_MIO_52_SLEW {slow} \
    CONFIG.PCW_MIO_53_IOTYPE {LVCMOS 1.8V} \
    CONFIG.PCW_MIO_53_PULLUP {disabled} \
    CONFIG.PCW_MIO_53_SLEW {slow} \
    CONFIG.PCW_MIO_5_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_5_SLEW {fast} \
    CONFIG.PCW_MIO_6_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_6_SLEW {fast} \
    CONFIG.PCW_MIO_7_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_7_SLEW {slow} \
    CONFIG.PCW_MIO_8_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_8_SLEW {fast} \
    CONFIG.PCW_MIO_9_IOTYPE {LVCMOS 3.3V} \
    CONFIG.PCW_MIO_9_PULLUP {disabled} \
    CONFIG.PCW_MIO_9_SLEW {slow} \
    CONFIG.PCW_MIO_TREE_PERIPHERALS {GPIO#Quad SPI Flash#Quad SPI Flash#Quad SPI Flash#Quad SPI Flash#Quad SPI Flash#Quad SPI Flash#GPIO#GPIO#GPIO#GPIO#GPIO#GPIO#GPIO#GPIO#GPIO#Enet 0#Enet 0#Enet 0#Enet\
0#Enet 0#Enet 0#Enet 0#Enet 0#Enet 0#Enet 0#Enet 0#Enet 0#GPIO#GPIO#GPIO#GPIO#GPIO#GPIO#GPIO#GPIO#GPIO#GPIO#GPIO#GPIO#SD 0#SD 0#SD 0#SD 0#SD 0#SD 0#SD 0#SD 0#UART 1#UART 1#GPIO#GPIO#Enet 0#Enet 0} \
    CONFIG.PCW_MIO_TREE_SIGNALS {gpio[0]#qspi0_ss_b#qspi0_io[0]#qspi0_io[1]#qspi0_io[2]#qspi0_io[3]/HOLD_B#qspi0_sclk#gpio[7]#gpio[8]#gpio[9]#gpio[10]#gpio[11]#gpio[12]#gpio[13]#gpio[14]#gpio[15]#tx_clk#txd[0]#txd[1]#txd[2]#txd[3]#tx_ctl#rx_clk#rxd[0]#rxd[1]#rxd[2]#rxd[3]#rx_ctl#gpio[28]#gpio[29]#gpio[30]#gpio[31]#gpio[32]#gpio[33]#gpio[34]#gpio[35]#gpio[36]#gpio[37]#gpio[38]#gpio[39]#clk#cmd#data[0]#data[1]#data[2]#data[3]#wp#cd#tx#rx#gpio[50]#gpio[51]#mdc#mdio}\
\
    CONFIG.PCW_PJTAG_PERIPHERAL_ENABLE {0} \
    CONFIG.PCW_PRESET_BANK0_VOLTAGE {LVCMOS 3.3V} \
    CONFIG.PCW_PRESET_BANK1_VOLTAGE {LVCMOS 1.8V} \
    CONFIG.PCW_QSPI_GRP_FBCLK_ENABLE {0} \
    CONFIG.PCW_QSPI_GRP_IO1_ENABLE {0} \
    CONFIG.PCW_QSPI_GRP_SINGLE_SS_ENABLE {1} \
    CONFIG.PCW_QSPI_GRP_SINGLE_SS_IO {MIO 1 .. 6} \
    CONFIG.PCW_QSPI_GRP_SS1_ENABLE {0} \
    CONFIG.PCW_QSPI_PERIPHERAL_ENABLE {1} \
    CONFIG.PCW_QSPI_PERIPHERAL_FREQMHZ {200} \
    CONFIG.PCW_QSPI_QSPI_IO {MIO 1 .. 6} \
    CONFIG.PCW_SD0_GRP_CD_ENABLE {1} \
    CONFIG.PCW_SD0_GRP_CD_IO {MIO 47} \
    CONFIG.PCW_SD0_GRP_POW_ENABLE {0} \
    CONFIG.PCW_SD0_GRP_WP_ENABLE {1} \
    CONFIG.PCW_SD0_GRP_WP_IO {MIO 46} \
    CONFIG.PCW_SD0_PERIPHERAL_ENABLE {1} \
    CONFIG.PCW_SD0_SD0_IO {MIO 40 .. 45} \
    CONFIG.PCW_SDIO_PERIPHERAL_FREQMHZ {50} \
    CONFIG.PCW_SDIO_PERIPHERAL_VALID {1} \
    CONFIG.PCW_SINGLE_QSPI_DATA_MODE {x4} \
    CONFIG.PCW_TTC0_PERIPHERAL_ENABLE {0} \
    CONFIG.PCW_UART1_GRP_FULL_ENABLE {0} \
    CONFIG.PCW_UART1_PERIPHERAL_ENABLE {1} \
    CONFIG.PCW_UART1_UART1_IO {MIO 48 .. 49} \
    CONFIG.PCW_UART_PERIPHERAL_FREQMHZ {50} \
    CONFIG.PCW_UART_PERIPHERAL_VALID {1} \
    CONFIG.PCW_UIPARAM_ACT_DDR_FREQ_MHZ {533.333374} \
    CONFIG.PCW_UIPARAM_DDR_BL {8} \
    CONFIG.PCW_UIPARAM_DDR_BOARD_DELAY0 {0.41} \
    CONFIG.PCW_UIPARAM_DDR_BOARD_DELAY1 {0.411} \
    CONFIG.PCW_UIPARAM_DDR_BOARD_DELAY2 {0.341} \
    CONFIG.PCW_UIPARAM_DDR_BOARD_DELAY3 {0.358} \
    CONFIG.PCW_UIPARAM_DDR_DQS_TO_CLK_DELAY_0 {0.025} \
    CONFIG.PCW_UIPARAM_DDR_DQS_TO_CLK_DELAY_1 {0.028} \
    CONFIG.PCW_UIPARAM_DDR_DQS_TO_CLK_DELAY_2 {0.001} \
    CONFIG.PCW_UIPARAM_DDR_DQS_TO_CLK_DELAY_3 {0.001} \
    CONFIG.PCW_UIPARAM_DDR_FREQ_MHZ {533.333313} \
    CONFIG.PCW_UIPARAM_DDR_MEMORY_TYPE {DDR 3} \
    CONFIG.PCW_UIPARAM_DDR_PARTNO {MT41J128M16 HA-15E} \
    CONFIG.PCW_UIPARAM_DDR_TRAIN_DATA_EYE {1} \
    CONFIG.PCW_UIPARAM_DDR_TRAIN_READ_GATE {1} \
    CONFIG.PCW_UIPARAM_DDR_TRAIN_WRITE_LEVEL {1} \
    CONFIG.PCW_UIPARAM_DDR_USE_INTERNAL_VREF {1} \
    CONFIG.PCW_USB0_PERIPHERAL_ENABLE {0} \
    CONFIG.PCW_USB_RESET_ENABLE {1} \
    CONFIG.PCW_USE_FABRIC_INTERRUPT {1} \
    CONFIG.PCW_USE_M_AXI_GP1 {1} \
    CONFIG.PCW_USE_S_AXI_HP0 {1} \
    CONFIG.PCW_USE_S_AXI_HP1 {0} \
    CONFIG.PCW_USE_S_AXI_HP2 {0} \
    CONFIG.PCW_USE_S_AXI_HP3 {0} \
    CONFIG.preset {ZedBoard} \
  ] $processing_system7_0


  # Create instance: xlconcat_0, and set properties
  set xlconcat_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat:2.1 xlconcat_0 ]
  set_property -dict [list \
    CONFIG.IN2_WIDTH {1} \
    CONFIG.NUM_PORTS {9} \
  ] $xlconcat_0


  # Create instance: xlconstant_0, and set properties
  set xlconstant_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 xlconstant_0 ]
  set_property CONFIG.CONST_VAL {0} $xlconstant_0


  # Create interface connections
  connect_bd_intf_net -intf_net Peripheral_IIC_0 [get_bd_intf_ports CAM_I2C] [get_bd_intf_pins processing_system7_0/IIC_1]
  connect_bd_intf_net -intf_net VideoPipeline_M00_AXI [get_bd_intf_pins VideoPipeline/M00_AXI] [get_bd_intf_pins processing_system7_0/S_AXI_HP0]
  connect_bd_intf_net -intf_net axi_gpio_0_GPIO [get_bd_intf_ports PMOD_A] [get_bd_intf_pins Peripheral/PMOD_A]
  connect_bd_intf_net -intf_net axi_iic_0_IIC [get_bd_intf_ports Touch_I2C] [get_bd_intf_pins processing_system7_0/IIC_0]
  connect_bd_intf_net -intf_net axi_interconnect_ap_ctrl_M00_AXI [get_bd_intf_pins VideoPipeline/s_axi_wr_cam] [get_bd_intf_pins axi_interconnect_ap_ctrl/M00_AXI]
  connect_bd_intf_net -intf_net axi_interconnect_ap_ctrl_M01_AXI [get_bd_intf_pins VideoPipeline/s_axi_wr_proc] [get_bd_intf_pins axi_interconnect_ap_ctrl/M01_AXI]
  connect_bd_intf_net -intf_net axi_interconnect_ap_ctrl_M02_AXI [get_bd_intf_pins VideoPipeline/s_axi_rd_cam] [get_bd_intf_pins axi_interconnect_ap_ctrl/M02_AXI]
  connect_bd_intf_net -intf_net axi_interconnect_ap_ctrl_M03_AXI [get_bd_intf_pins VideoPipeline/s_axi_mix] [get_bd_intf_pins axi_interconnect_ap_ctrl/M03_AXI]
  connect_bd_intf_net -intf_net axi_interconnect_ap_ctrl_M04_AXI [get_bd_intf_pins VideoPipeline/s_axi_csc_cam] [get_bd_intf_pins axi_interconnect_ap_ctrl/M04_AXI]
  connect_bd_intf_net -intf_net axi_interconnect_ap_ctrl_M05_AXI [get_bd_intf_pins VideoPipeline/s_axi_tpg] [get_bd_intf_pins axi_interconnect_ap_ctrl/M05_AXI]
  connect_bd_intf_net -intf_net axi_interconnect_reg_M00_AXI [get_bd_intf_pins Peripheral/S_AXI1] [get_bd_intf_pins axi_interconnect_reg/M00_AXI]
  connect_bd_intf_net -intf_net axi_interconnect_reg_M01_AXI [get_bd_intf_pins Peripheral/S_AXI_MEM] [get_bd_intf_pins axi_interconnect_reg/M01_AXI]
  connect_bd_intf_net -intf_net axi_interconnect_reg_M02_AXI [get_bd_intf_pins Touch_Intr_ctrl_0/S00_AXI] [get_bd_intf_pins axi_interconnect_reg/M02_AXI]
  connect_bd_intf_net -intf_net processing_system7_0_DDR [get_bd_intf_ports DDR_0] [get_bd_intf_pins processing_system7_0/DDR]
  connect_bd_intf_net -intf_net processing_system7_0_FIXED_IO [get_bd_intf_ports FIXED_IO_0] [get_bd_intf_pins processing_system7_0/FIXED_IO]
  connect_bd_intf_net -intf_net processing_system7_0_M_AXI_GP0 [get_bd_intf_pins axi_interconnect_reg/S00_AXI] [get_bd_intf_pins processing_system7_0/M_AXI_GP0]
  connect_bd_intf_net -intf_net processing_system7_0_M_AXI_GP1 [get_bd_intf_pins axi_interconnect_ap_ctrl/S00_AXI] [get_bd_intf_pins processing_system7_0/M_AXI_GP1]
  connect_bd_intf_net -intf_net s_axis_vid_proc_1 [get_bd_intf_ports s_axis_vid_proc] [get_bd_intf_pins VideoPipeline/s_axis_vid_proc]
  connect_bd_intf_net -intf_net s_axis_video_0_1 [get_bd_intf_ports s_axis_cam_in] [get_bd_intf_pins VideoPipeline/s_axis_cam_in]
  connect_bd_intf_net -intf_net v_mix_0_m_axis_video [get_bd_intf_ports m_axis_cam_out] [get_bd_intf_pins VideoPipeline/m_axis_cam_out]

  # Create port connections
  connect_bd_net -net ARESETN_1 [get_bd_pins Clk_n_Rst/axi_interconnect_aresetn] [get_bd_pins VideoPipeline/INTERCONNECT_ARESETN] [get_bd_pins axi_interconnect_ap_ctrl/ARESETN]
  connect_bd_net -net Clk_n_Rst_clk_cam_mclk_0 [get_bd_ports clk_cam_mclk] [get_bd_pins Clk_n_Rst/clk_cam_mclk]
  connect_bd_net -net Net [get_bd_ports Touch_Intr] [get_bd_pins Touch_Intr_ctrl_0/To_device_pad]
  connect_bd_net -net Peripheral_ip2intc_irpt [get_bd_pins Peripheral/pmod_intr] [get_bd_pins xlconcat_0/In0]
  connect_bd_net -net Peripheral_mem_a_0 [get_bd_ports mem_a] [get_bd_pins Peripheral/mem_a_0]
  connect_bd_net -net Peripheral_mem_cen_0 [get_bd_ports mem_cen] [get_bd_pins Peripheral/mem_cen_0]
  connect_bd_net -net Peripheral_mem_dq_o_0 [get_bd_ports mem_dq_o] [get_bd_pins Peripheral/mem_dq_o_0]
  connect_bd_net -net Peripheral_mem_oen_0 [get_bd_ports mem_oen] [get_bd_pins Peripheral/mem_oen_0]
  connect_bd_net -net Peripheral_mem_wen_0 [get_bd_ports mem_wen] [get_bd_pins Peripheral/mem_wen_0]
  connect_bd_net -net Touch_Intr_ctrl_0_interrupt_pin [get_bd_pins Touch_Intr_ctrl_0/interrupt_pin] [get_bd_pins xlconcat_0/In3]
  connect_bd_net -net VideoPipeline_interrupt [get_bd_pins VideoPipeline/tpg_intr] [get_bd_pins xlconcat_0/In8]
  connect_bd_net -net VideoPipeline_rd_cam_intr [get_bd_pins VideoPipeline/rd_cam_intr] [get_bd_pins xlconcat_0/In6]
  connect_bd_net -net VideoPipeline_rd_ovr_intr [get_bd_pins VideoPipeline/mix_intr] [get_bd_pins xlconcat_0/In7]
  connect_bd_net -net VideoPipeline_wr_cam_intr [get_bd_pins VideoPipeline/wr_cam_intr] [get_bd_pins xlconcat_0/In4]
  connect_bd_net -net VideoPipeline_wr_proc_intr [get_bd_pins VideoPipeline/wr_proc_intr] [get_bd_pins xlconcat_0/In5]
  connect_bd_net -net clk_wiz_0_clk_img [get_bd_ports img_aclk] [get_bd_pins Clk_n_Rst/img_aclk]
  connect_bd_net -net clk_wiz_0_clk_reg [get_bd_ports reg_aclk] [get_bd_pins Clk_n_Rst/reg_aclk] [get_bd_pins Peripheral/reg_aclk] [get_bd_pins Touch_Intr_ctrl_0/s00_axi_aclk] [get_bd_pins axi_interconnect_reg/ACLK] [get_bd_pins axi_interconnect_reg/M00_ACLK] [get_bd_pins axi_interconnect_reg/M01_ACLK] [get_bd_pins axi_interconnect_reg/M02_ACLK] [get_bd_pins axi_interconnect_reg/S00_ACLK] [get_bd_pins processing_system7_0/M_AXI_GP0_ACLK]
  connect_bd_net -net clk_wiz_0_m_axi_aclk [get_bd_ports m_axi_aclk] [get_bd_pins Clk_n_Rst/m_axi_aclk] [get_bd_pins VideoPipeline/m_axi_aclk] [get_bd_pins axi_interconnect_ap_ctrl/ACLK] [get_bd_pins axi_interconnect_ap_ctrl/M00_ACLK] [get_bd_pins axi_interconnect_ap_ctrl/M01_ACLK] [get_bd_pins axi_interconnect_ap_ctrl/M02_ACLK] [get_bd_pins axi_interconnect_ap_ctrl/M03_ACLK] [get_bd_pins axi_interconnect_ap_ctrl/M04_ACLK] [get_bd_pins axi_interconnect_ap_ctrl/M05_ACLK] [get_bd_pins axi_interconnect_ap_ctrl/S00_ACLK] [get_bd_pins processing_system7_0/M_AXI_GP1_ACLK] [get_bd_pins processing_system7_0/S_AXI_HP0_ACLK]
  connect_bd_net -net ext_irq_in_1 [get_bd_ports ext_irq_in] [get_bd_pins xlconcat_0/In2]
  connect_bd_net -net mem_dq_i_0_1 [get_bd_ports mem_dq_i] [get_bd_pins Peripheral/mem_dq_i_0]
  connect_bd_net -net proc_sys_reset_axi_peripheral_aresetn [get_bd_ports m_axi_aresetn] [get_bd_pins Clk_n_Rst/m_axi_aresetn] [get_bd_pins VideoPipeline/S_ARESETN] [get_bd_pins axi_interconnect_ap_ctrl/M00_ARESETN] [get_bd_pins axi_interconnect_ap_ctrl/M01_ARESETN] [get_bd_pins axi_interconnect_ap_ctrl/M02_ARESETN] [get_bd_pins axi_interconnect_ap_ctrl/M03_ARESETN] [get_bd_pins axi_interconnect_ap_ctrl/M04_ARESETN] [get_bd_pins axi_interconnect_ap_ctrl/M05_ARESETN] [get_bd_pins axi_interconnect_ap_ctrl/S00_ARESETN]
  connect_bd_net -net proc_sys_reset_reg_interconnect_aresetn [get_bd_pins Clk_n_Rst/reg_interconnect_aresetn1] [get_bd_pins axi_interconnect_reg/ARESETN]
  connect_bd_net -net proc_sys_reset_reg_peripheral_aresetn [get_bd_ports reg_aresetn] [get_bd_pins Clk_n_Rst/reg_aresetn] [get_bd_pins Peripheral/s_axi_aresetn] [get_bd_pins Touch_Intr_ctrl_0/s00_axi_aresetn] [get_bd_pins axi_interconnect_reg/M00_ARESETN] [get_bd_pins axi_interconnect_reg/M01_ARESETN] [get_bd_pins axi_interconnect_reg/M02_ARESETN] [get_bd_pins axi_interconnect_reg/S00_ARESETN]
  connect_bd_net -net processing_system7_0_FCLK_CLK0 [get_bd_pins Clk_n_Rst/clk_in] [get_bd_pins processing_system7_0/FCLK_CLK0]
  connect_bd_net -net processing_system7_0_FCLK_RESET0_N [get_bd_pins Clk_n_Rst/ext_resetn] [get_bd_pins processing_system7_0/FCLK_RESET0_N]
  connect_bd_net -net processing_system7_0_GPIO_O [get_bd_pins VideoPipeline/reset_in] [get_bd_pins processing_system7_0/GPIO_O]
  connect_bd_net -net xlconcat_0_dout [get_bd_pins processing_system7_0/IRQ_F2P] [get_bd_pins xlconcat_0/dout]
  connect_bd_net -net xlconstant_0_dout [get_bd_pins xlconcat_0/In1] [get_bd_pins xlconstant_0/dout]

  # Create address segments
  assign_bd_address -offset 0x40010000 -range 0x00010000 -target_address_space [get_bd_addr_spaces processing_system7_0/Data] [get_bd_addr_segs Peripheral/AXI_PMOD/S_AXI/Reg] -force
  assign_bd_address -offset 0x40020000 -range 0x00010000 -target_address_space [get_bd_addr_spaces processing_system7_0/Data] [get_bd_addr_segs Touch_Intr_ctrl_0/S00_AXI/S00_AXI_reg] -force
  assign_bd_address -offset 0x40000000 -range 0x00010000 -target_address_space [get_bd_addr_spaces processing_system7_0/Data] [get_bd_addr_segs Peripheral/axi_emc_0/S_AXI_MEM/Mem0] -force
  assign_bd_address -offset 0x83C20000 -range 0x00010000 -target_address_space [get_bd_addr_spaces processing_system7_0/Data] [get_bd_addr_segs VideoPipeline/v_frmbuf_rd_cam/s_axi_CTRL/Reg] -force
  assign_bd_address -offset 0x83C10000 -range 0x00010000 -target_address_space [get_bd_addr_spaces processing_system7_0/Data] [get_bd_addr_segs VideoPipeline/v_frmbuf_wr_proc/s_axi_CTRL/Reg] -force
  assign_bd_address -offset 0x83C00000 -range 0x00010000 -target_address_space [get_bd_addr_spaces processing_system7_0/Data] [get_bd_addr_segs VideoPipeline/v_frmbuf_wr_cam/s_axi_CTRL/Reg] -force
  assign_bd_address -offset 0x83C30000 -range 0x00010000 -target_address_space [get_bd_addr_spaces processing_system7_0/Data] [get_bd_addr_segs VideoPipeline/v_mix/s_axi_CTRL/Reg] -force
  assign_bd_address -offset 0x83C40000 -range 0x00010000 -target_address_space [get_bd_addr_spaces processing_system7_0/Data] [get_bd_addr_segs VideoPipeline/v_csc_cam/s_axi_ctrl/Reg] -force
  assign_bd_address -offset 0x83C50000 -range 0x00010000 -target_address_space [get_bd_addr_spaces processing_system7_0/Data] [get_bd_addr_segs VideoPipeline/v_tpg/s_axi_CTRL/Reg] -force
  assign_bd_address -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces VideoPipeline/v_frmbuf_rd_cam/Data_m_axi_mm_video] [get_bd_addr_segs processing_system7_0/S_AXI_HP0/HP0_DDR_LOWOCM] -force
  assign_bd_address -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces VideoPipeline/v_frmbuf_wr_cam/Data_m_axi_mm_video] [get_bd_addr_segs processing_system7_0/S_AXI_HP0/HP0_DDR_LOWOCM] -force
  assign_bd_address -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces VideoPipeline/v_frmbuf_wr_proc/Data_m_axi_mm_video] [get_bd_addr_segs processing_system7_0/S_AXI_HP0/HP0_DDR_LOWOCM] -force
  assign_bd_address -offset 0x00000000 -range 0x20000000 -target_address_space [get_bd_addr_spaces VideoPipeline/v_mix/Data_m_axi_mm_video1] [get_bd_addr_segs processing_system7_0/S_AXI_HP0/HP0_DDR_LOWOCM] -force


  # Restore current instance
  current_bd_instance $oldCurInst

  save_bd_design
}
# End of create_root_design()


##################################################################
# MAIN FLOW
##################################################################

create_root_design ""


common::send_gid_msg -ssname BD::TCL -id 2053 -severity "WARNING" "This Tcl script was generated from a block design that has not been validated. It is possible that design <$design_name> may result in errors during validation."

