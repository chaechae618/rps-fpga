`timescale 1ns / 1ps
/*-------------------------------------------------------------------------
--                                                                         
--   Copyright (c) Libertron Co., LTD. 2022                                
--   ALL RIGHTS RESERVED                                                   
--                                                                         
--   THIS PROGRAM IS THE PROPERTY OF Libertron Co., LTD. AND IS            
--   BEING PROVIDED TO YOU PURSUANT TO A LICENSE AGREEMENT THAT            
--   SETS FORTH CERTAIN TERMS AND CONDITIONS FOR USE OF THIS PROGRAM.      
--   YOU MAY NOT COPY, DISTRIBUTE, USE OR OTHERWISE CREATE DERIVATIVES     
--   OF THIS SOFTWARE EXCEPT AS PROVIDED IN THE LICENSE AGREEMENT.         
-- IP Name        : FLC Design Top Module                                  
-- IP Revision    : 1                                                      
-- File Name      : FLC_FPGA_Design_top.v                                  
-- File Revision  : 1.0                                                    
-- Date           : 2022/11/11                                             
-- Synthesis Tool : Vivado 2021.1                                          
-- Authors        : Libertron R&D Center                                   
-- IP Revision History                                                     
--                                                                         
--                                                                         
--                                                                         
-------------------------------------------------------------------------*/


module FLC_FPGA_Design_top
(
//----------------------------------------------------------------------
// ZYNQ System Signal
//----------------------------------------------------------------------
inout  wire [14:0]   DDR_0_addr                 ,
inout  wire [2:0]    DDR_0_ba                   ,
inout  wire          DDR_0_cas_n                ,
inout  wire          DDR_0_ck_n                 ,
inout  wire          DDR_0_ck_p                 ,
inout  wire          DDR_0_cke                  ,
inout  wire          DDR_0_cs_n                 ,
inout  wire [3:0]    DDR_0_dm                   ,
inout  wire [31:0]   DDR_0_dq                   ,
inout  wire [3:0]    DDR_0_dqs_n                ,
inout  wire [3:0]    DDR_0_dqs_p                ,
inout  wire          DDR_0_odt                  ,
inout  wire          DDR_0_ras_n                ,
inout  wire          DDR_0_reset_n              ,
inout  wire          DDR_0_we_n                 ,
inout  wire          FIXED_IO_0_ddr_vrn         ,
inout  wire          FIXED_IO_0_ddr_vrp         ,
inout  wire [53:0]   FIXED_IO_0_mio             ,
inout  wire          FIXED_IO_0_ps_clk          ,
inout  wire          FIXED_IO_0_ps_porb         ,
inout  wire          FIXED_IO_0_ps_srstb        ,
//----------------------------------------------------------------------
// Camera Interface
//----------------------------------------------------------------------
output wire          CAM_rstb                   ,
output wire          CAM_mclk_out               ,
input  wire          CAM_pclk_in                ,
input  wire          CAM_hsync_in               ,
input  wire          CAM_vsync_in               ,
input  wire [15:0]   CAM_data_in                ,
inout  wire          CAM_I2C_scl                ,
inout  wire          CAM_I2C_sda                ,
input  wire          CAM_IRQ_in                 ,
//----------------------------------------------------------------------
// LCD Interface
//----------------------------------------------------------------------
output wire [23:0]   LCD_data_out               ,
output wire          LCD_hsync_out              ,
output wire          LCD_vsync_out              ,
output wire          LCD_dvalid_out             ,
output wire          LCD_pclk_out               ,
output wire          LCD_rstb                   ,
output wire          LCD_mode                   ,
output wire          LCD_shlr                   ,
output wire          LCD_updn                   ,
output wire          LCD_dith                   ,
output wire          LCD_W_LED_en               ,
output wire          LCD_W_LED_ctrl             ,
output wire          LCD_DRV_ctrl               ,
//----------------------------------------------------------------------
// Touch Interface
//----------------------------------------------------------------------
output wire          Touch_rstb                 ,
inout  wire          Touch_Intr                 ,
inout  wire          Touch_I2C_scl              ,
inout  wire          Touch_I2C_sda              ,
//----------------------------------------------------------------------
// PMOD
//----------------------------------------------------------------------
inout  wire [7:0]    PMOD_A
);


/***********************************************************************
// Function Define
***********************************************************************/
function integer clog2b
(
input integer value
);

integer val;

begin
   val = value - 1;
   for (clog2b = 1; val > 1; clog2b = clog2b + 1) begin
      val = val >> 1;
   end
end

endfunction


/***********************************************************************
// Parameter Define
***********************************************************************/
// Image Sensor Receiver
localparam MAX_DEC_WIDTH      = 16;
// Image Info
localparam IMG_DATA_MAX_WIDTH = 16;
localparam IMG_HSIZE_WIDTH    = 12;
localparam IMG_VSIZE_WIDTH    = 12;
localparam STR_DATA_WIDTH     = 24;
// LCD
localparam LCD_IMG_HSIZE      =  800    ;
localparam LCD_IMG_VSIZE      =  480    ;
localparam LCD_BPP            =  16     ;
localparam LCD_Tvw            =  12'd10 ; // VSYNC Pulse Width
localparam LCD_Tvbp           =  12'd23 ; // VSYNC Back Porch
localparam LCD_Tvfp           =  12'd22 ; // Vertical Front Porch
localparam LCD_Tvdw           =  12'd480; // Vertical valid data width
localparam LCD_Thw            =  12'd20 ; // HSYNC Pulse Width        
localparam LCD_Thbp           =  12'd46 ; // HSYNC Back Porch         
localparam LCD_Thfp           =  12'd210; // Horizontal Front Porch     
localparam LCD_Thdw           =  12'd800; // Horizontal valid data width
localparam LCD_BIT_WIDTH      =  24     ;
localparam LCD_SYNC_POL       =  3'b000 ; // HSYNC, VSYNC Active Low
                                          // DE Active High


/***********************************************************************
// Register Define
***********************************************************************/


/***********************************************************************
// Wire Define
***********************************************************************/
// Clock
wire                       m_axi_aclk              ;
wire                       reg_aclk                ;
wire                       cam_aclk                ;
wire                       img_aclk                ;
// Reset
wire                       m_axi_aresetn           ;
wire                       reg_aresetn             ;
wire                       cam_aresetn             ;
// Interrupt
wire [0:0]                 irq_in                  ;
// Register File
wire [31:0]                cpu_addr_in             ;
wire [0:0]                 cpu_csb_in              ;
wire [31:0]                cpu_dout                ;
wire [31:0]                cpu_din                 ;
wire [0:0]                 cpu_rdb_in              ;
wire                       cpu_wrb_in              ;
wire                       decoder_en              ;
wire [0:0]                 dec_bit_mode            ;
wire                       ptg_paten               ;
wire [03:0]                ptg_patsel              ;
wire [23:0]                ptg_bgcolor             ;
wire [IMG_HSIZE_WIDTH-1:0] win_pos_x               ;
wire [IMG_VSIZE_WIDTH-1:0] win_pos_y               ;
wire [IMG_HSIZE_WIDTH-1:0] win_len_x               ;
wire [IMG_VSIZE_WIDTH-1:0] win_len_y               ;
// Image Sensor Receiver
wire [15:0]                cam_data                ;
wire                       cam_hsync               ;
wire                       cam_vsync               ;
wire                       cam_dvalid              ;
wire                       cam_field               ;
// Video Crop
wire [15:0]                cam_crop_data           ;
wire                       cam_crop_hsync          ;
wire                       cam_crop_vsync          ;
wire                       cam_crop_dvalid         ;
// Video to AXI-Stream
wire [23:0]                s_axis_cam_in_tdata     ;
wire                       s_axis_cam_in_tdest     ;
wire                       s_axis_cam_in_tid       ;
wire [2:0]                 s_axis_cam_in_tkeep     ;
wire                       s_axis_cam_in_tlast     ;
wire                       s_axis_cam_in_tready    ;
wire [2:0]                 s_axis_cam_in_tstrb     ;
wire                       s_axis_cam_in_tuser     ;
wire                       s_axis_cam_in_tvalid    ;
// Video Processing
wire [23:0]                s_axis_vid_proc_tdata   ;
wire [0:0]                 s_axis_vid_proc_tdest   ;
wire [0:0]                 s_axis_vid_proc_tid     ;
wire [2:0]                 s_axis_vid_proc_tkeep   ;
wire [0:0]                 s_axis_vid_proc_tlast   ;
wire                       s_axis_vid_proc_tready  ;
wire [2:0]                 s_axis_vid_proc_tstrb   ;
wire [0:0]                 s_axis_vid_proc_tuser   ;
wire                       s_axis_vid_proc_tvalid  ;
// Video Mixer
wire [23:0]                m_axis_cam_out_tdata    ;
wire [0:0]                 m_axis_cam_out_tdest    ;
wire [0:0]                 m_axis_cam_out_tid      ;
wire [2:0]                 m_axis_cam_out_tkeep    ;
wire [0:0]                 m_axis_cam_out_tlast    ;
wire                       m_axis_cam_out_tready   ;
wire [2:0]                 m_axis_cam_out_tstrb    ;
wire [0:0]                 m_axis_cam_out_tuser    ;
wire                       m_axis_cam_out_tvalid   ;
// LCD Controller
wire [23:0]                s_axis_vid_out_tdata    ;
wire [0:0]                 s_axis_vid_out_tlast    ;
wire                       s_axis_vid_out_tready   ;
wire [0:0]                 s_axis_vid_out_tuser    ;
wire                       s_axis_vid_out_tvalid   ;
wire [23:0]                LCD_data_out_rbg        ;


/***********************************************************************
// Interconnect
***********************************************************************/
// Interrupt
assign irq_in                 = {CAM_IRQ_in};
// Video Processing
assign s_axis_vid_proc_tdest  = 1'b0;
assign s_axis_vid_proc_tid    = 1'b0;
assign s_axis_vid_proc_tkeep  = 3'b111;
assign s_axis_vid_proc_tstrb  = 3'b111;
assign s_axis_cam_in_tdest    = 1'b0;
assign s_axis_cam_in_tid      = 1'b0;
assign s_axis_cam_in_tkeep    = 3'b111;
assign s_axis_cam_in_tstrb    = 3'b111;

/***********************************************************************
// Reset Generation
***********************************************************************/
xpm_cdc_sync_rst
#(
 .DEST_SYNC_FF    (4), // integer; range: 2-10
 .INIT            (1), // integer; 0=initialize synchronization registers to 0,
                       //          1=initialize synchronization registers to 1
 .SIM_ASSERT_CHK  (0)  // integer; 0=disable simulation messages, 1=enable simulation messages
)
cam_rstb_inst
(
 .src_rst   (m_axi_aresetn    ),
 .dest_clk  (cam_aclk         ),
 .dest_rst  (cam_aresetn      )
);


/***********************************************************************
// Clock Buffer
***********************************************************************/
//BUFG cam_aclk_bufg_inst (.I(CAM_pclk_in), .O(cam_aclk));
assign cam_aclk = CAM_pclk_in;


/***********************************************************************
// Video Processing Block
***********************************************************************/
VidProc_wrapper
vid_proc_inst
(
 // ZYNQ System Signal
 .DDR_0_addr                  (DDR_0_addr                ),
 .DDR_0_ba                    (DDR_0_ba                  ),
 .DDR_0_cas_n                 (DDR_0_cas_n               ),
 .DDR_0_ck_n                  (DDR_0_ck_n                ),
 .DDR_0_ck_p                  (DDR_0_ck_p                ),
 .DDR_0_cke                   (DDR_0_cke                 ),
 .DDR_0_cs_n                  (DDR_0_cs_n                ),
 .DDR_0_dm                    (DDR_0_dm                  ),
 .DDR_0_dq                    (DDR_0_dq                  ),
 .DDR_0_dqs_n                 (DDR_0_dqs_n               ),
 .DDR_0_dqs_p                 (DDR_0_dqs_p               ),
 .DDR_0_odt                   (DDR_0_odt                 ),
 .DDR_0_ras_n                 (DDR_0_ras_n               ),
 .DDR_0_reset_n               (DDR_0_reset_n             ),
 .DDR_0_we_n                  (DDR_0_we_n                ),
 .FIXED_IO_0_ddr_vrn          (FIXED_IO_0_ddr_vrn        ),
 .FIXED_IO_0_ddr_vrp          (FIXED_IO_0_ddr_vrp        ),
 .FIXED_IO_0_mio              (FIXED_IO_0_mio            ),
 .FIXED_IO_0_ps_clk           (FIXED_IO_0_ps_clk         ),
 .FIXED_IO_0_ps_porb          (FIXED_IO_0_ps_porb        ),
 .FIXED_IO_0_ps_srstb         (FIXED_IO_0_ps_srstb       ),
 // Clock
 .m_axi_aclk                  (m_axi_aclk                ),
 .reg_aclk                    (reg_aclk                  ),
 .img_aclk                    (img_aclk                  ),
 .clk_cam_mclk                (CAM_mclk_out              ),
 // Reset
 .m_axi_aresetn               (m_axi_aresetn             ),
 .reg_aresetn                 (reg_aresetn               ),
 // Interrupt
 .ext_irq_in                  (irq_in                    ),
 // PMOD Signal
 .PMOD_A_tri_io               (PMOD_A                    ),
 // Camera I2C
 .CAM_I2C_scl_io              (CAM_I2C_scl               ),
 .CAM_I2C_sda_io              (CAM_I2C_sda               ),
 // Touch Signal
 .Touch_Intr                  (Touch_Intr                ),   // un-commented: IOBUF in Touch_Intr_ctrl needs the pad (Vivado 2025.2 placer error otherwise)
 .Touch_I2C_scl_io            (Touch_I2C_scl             ),
 .Touch_I2C_sda_io            (Touch_I2C_sda             ),
 // Register Interface
 .mem_a                       (cpu_addr_in               ),
 .mem_cen                     (cpu_csb_in                ),
 .mem_dq_i                    (cpu_dout                  ),
 .mem_dq_o                    (cpu_din                   ),
 .mem_oen                     (cpu_rdb_in                ),
 .mem_wen                     (cpu_wrb_in                ),
 // Camera Input Interface
 .s_axis_cam_in_tdata         (s_axis_cam_in_tdata       ),
 .s_axis_cam_in_tdest         (s_axis_cam_in_tdest       ),
 .s_axis_cam_in_tid           (s_axis_cam_in_tid         ),
 .s_axis_cam_in_tkeep         (s_axis_cam_in_tkeep       ),
 .s_axis_cam_in_tlast         (s_axis_cam_in_tlast       ),
 .s_axis_cam_in_tready        (s_axis_cam_in_tready      ),
 .s_axis_cam_in_tstrb         (s_axis_cam_in_tstrb       ),
 .s_axis_cam_in_tuser         (s_axis_cam_in_tuser       ),
 .s_axis_cam_in_tvalid        (s_axis_cam_in_tvalid      ),
 // Video Processing Input Interface
 .s_axis_vid_proc_tdata       (s_axis_vid_proc_tdata     ),
 .s_axis_vid_proc_tdest       (s_axis_vid_proc_tdest     ),
 .s_axis_vid_proc_tid         (s_axis_vid_proc_tid       ),
 .s_axis_vid_proc_tkeep       (s_axis_vid_proc_tkeep     ),
 .s_axis_vid_proc_tlast       (s_axis_vid_proc_tlast     ),
 .s_axis_vid_proc_tready      (s_axis_vid_proc_tready    ),
 .s_axis_vid_proc_tstrb       (s_axis_vid_proc_tstrb     ),
 .s_axis_vid_proc_tuser       (s_axis_vid_proc_tuser     ),
 .s_axis_vid_proc_tvalid      (s_axis_vid_proc_tvalid    ),
 // Camera Output Interface
 .m_axis_cam_out_tdata        (m_axis_cam_out_tdata      ),
 .m_axis_cam_out_tdest        (m_axis_cam_out_tdest      ),
 .m_axis_cam_out_tid          (m_axis_cam_out_tid        ),
 .m_axis_cam_out_tkeep        (m_axis_cam_out_tkeep      ),
 .m_axis_cam_out_tlast        (m_axis_cam_out_tlast      ),
 .m_axis_cam_out_tready       (m_axis_cam_out_tready     ),
 .m_axis_cam_out_tstrb        (m_axis_cam_out_tstrb      ),
 .m_axis_cam_out_tuser        (m_axis_cam_out_tuser      ),
 .m_axis_cam_out_tvalid       (m_axis_cam_out_tvalid     )
);
//assign s_axis_vid_proc_tready = 1'b1;


/***********************************************************************
// Register File
***********************************************************************/
host_inf  
#(
 .HOST_BASE_ADDR  (32'h4000_0000 )
)
host_inf_inst
(
// Input Signal Define
 .clk             (reg_aclk      ),
 .rstb            (reg_aresetn   ),
 .cpu_csb_in      (cpu_csb_in    ),
 .cpu_wrb_in      (cpu_wrb_in    ),
 .cpu_rdb_in      (cpu_rdb_in    ),
 .cpu_addr_in     (cpu_addr_in   ),
 .cpu_din         (cpu_din       ),
// Output Signal Define
 .cpu_dout        (cpu_dout      ),
 .CAM_rstb        (CAM_rstb      ),
 .LCD_rstb        (LCD_rstb      ),
 .Touch_rstb      (Touch_rstb    ),
 .LCD_mode        (LCD_mode      ),
 .LCD_shlr        (LCD_shlr      ),
 .LCD_updn        (LCD_updn      ),
 .LCD_dith        (LCD_dith      ),
 .LCD_W_LED_en    (LCD_W_LED_en  ),
 .LCD_W_LED_ctrl  (LCD_W_LED_ctrl),
 .LCD_DRV_ctrl    (LCD_DRV_ctrl  ),
 .decoder_en      (decoder_en    ),
 .dec_bit_mode    (dec_bit_mode  ),
 .ptg_paten       (ptg_paten     ),
 .ptg_patsel      (ptg_patsel    ),
 .ptg_bgcolor     (ptg_bgcolor   ),
 .win_pos_x       (win_pos_x     ),
 .win_pos_y       (win_pos_y     ),
 .win_len_x       (win_len_x     ),
 .win_len_y       (win_len_y     )
);


/***********************************************************************
// Image Sensor Receiver
***********************************************************************/
BT1120Decoder
#(
 .MAX_WIDTH          (MAX_DEC_WIDTH    )
)
bt1120_dec_inst
(
// System Signals
 .reg_aclk           (reg_aclk         ),
 .img_aclk           (cam_aclk         ),
 .img_aresetn        (cam_aresetn      ),
// BT.1120 Input Signals
 .bt1120_data        (CAM_data_in      ),
 .bt1120_hsync       (CAM_hsync_in     ),
 .bt1120_vsync       (CAM_vsync_in     ),
 .bt1120_dvalid      (CAM_hsync_in     ),
// AXI-Stream Output Signals
 .img_data           (cam_data         ),
 .img_hsync          (cam_hsync        ),
 .img_vsync          (cam_vsync        ),
 .img_dvalid         (cam_dvalid       ),
 .img_field          (cam_field        ),
// Register Interface Signals
 .decoder_en         (decoder_en       ),
 .dec_bit_mode       (dec_bit_mode     )
);


/***********************************************************************
// Video Crop
***********************************************************************/
VideoCrop
#(
 .IMG_DATA_MAX_WIDTH (IMG_DATA_MAX_WIDTH  ),
 .IMG_HSIZE_WIDTH    (IMG_HSIZE_WIDTH     ),
 .IMG_VSIZE_WIDTH    (IMG_VSIZE_WIDTH     )
)
vid_crop_inst
(
// System Signals
 .reg_aclk           (reg_aclk            ),
 .img_aclk           (cam_aclk            ),
 .img_aresetn        (cam_aresetn         ),
// Video Input Signals
 .img_hsync          (cam_hsync           ),
 .img_vsync          (cam_vsync           ),
 .img_dvalid         (cam_dvalid          ),
 .img_data           (cam_data            ),
// Video Output Signals
 .img_out_hsync      (cam_crop_hsync      ),
 .img_out_vsync      (cam_crop_vsync      ),
 .img_out_dvalid     (cam_crop_dvalid     ),
 .img_out_data       (cam_crop_data       ),
// Register Interface Signals
 .img_hsize          ('d1920              ),
 .img_vsize          ('d1080              ),
 .win_pos_x          (win_pos_x           ),
 .win_pos_y          (win_pos_y           ),
 .win_len_x          (win_len_x           ),
 .win_len_y          (win_len_y           )
);


/***********************************************************************
// Video to AXI-Stream
***********************************************************************/
VideoToAXIStream
#(
 .IMG_DATA_MAX_WIDTH (IMG_DATA_MAX_WIDTH  ),
 .IMG_HSIZE_WIDTH    (IMG_HSIZE_WIDTH     ),
 .IMG_VSIZE_WIDTH    (IMG_VSIZE_WIDTH     ),
 .STR_DATA_WIDTH     (STR_DATA_WIDTH      )
)
vid_to_axis_inst
(
// System Signals
 .reg_aclk           (reg_aclk            ),
 .img_aclk           (cam_aclk            ),
 .m_axis_aclk        (m_axi_aclk          ),
 .m_axis_aresetn     (m_axi_aresetn       ),
// IS Input Signals
 .img_hsync          (cam_crop_hsync      ),
 .img_vsync          (cam_crop_vsync      ),
 .img_dvalid         (cam_crop_dvalid     ),
 .img_data           (cam_crop_data       ),
// AXI-Stream Output Signals
 .m_axis_tdata       (s_axis_cam_in_tdata ),
 .m_axis_tvalid      (s_axis_cam_in_tvalid),
 .m_axis_tready      (s_axis_cam_in_tready),
 .m_axis_tlast       (s_axis_cam_in_tlast ),
 .m_axis_tuser       (s_axis_cam_in_tuser ),
// Register Interface Signals
 .img_hsize          ('d1920              ),
 .img_vsize          ('d1080              ),
 .recv_done          (                    )
);


/***********************************************************************
// User Video Processing Module
***********************************************************************/
AXISVideoGen
#(
 .IMG_HSIZE_WIDTH       (IMG_HSIZE_WIDTH  ),
 .IMG_VSIZE_WIDTH       (IMG_VSIZE_WIDTH  ),
 .STR_DATA_WIDTH        (STR_DATA_WIDTH   )
)
pat_gen_inst
(
// System Signals
 .reg_aclk              (reg_aclk                  ),
 .m_axis_aclk           (m_axi_aclk                ),
 .m_axis_aresetn        (m_axi_aresetn             ),
// AXI-Stream Main Out Signals
 .m_axis_tdata          (s_axis_vid_proc_tdata     ),
 .m_axis_tvalid         (s_axis_vid_proc_tvalid    ),
 .m_axis_tready         (s_axis_vid_proc_tready    ),
 .m_axis_tlast          (s_axis_vid_proc_tlast     ),
 .m_axis_tuser          (s_axis_vid_proc_tuser     ),
// Register Interface Signals
 .img_hsize             (LCD_IMG_HSIZE             ),
 .img_vsize             (LCD_IMG_VSIZE             ),
 .mix_paten             (ptg_paten                 ),
 .mix_patsel            (ptg_patsel                ),
 .mix_bgcolor           (ptg_bgcolor               )
);


/***********************************************************************
// LCD Controller
***********************************************************************/
AXIStreamToVideo
#(
 .IMG_DATA_MAX_WIDTH    (LCD_BIT_WIDTH          ),
 .IMG_HSIZE_WIDTH       (IMG_HSIZE_WIDTH        ),
 .IMG_VSIZE_WIDTH       (IMG_VSIZE_WIDTH        ),
 .STR_DATA_WIDTH        (STR_DATA_WIDTH         )
)
lcd_ctrl_inst
(
// System Signals
 .reg_aclk              (reg_aclk               ),
 .img_aclk              (img_aclk               ),
 .m_axis_aclk           (m_axi_aclk             ),
 .m_axis_aresetn        (m_axi_aresetn          ),
// AXI-Stream In Signals
 .s_axis_tdata          (m_axis_cam_out_tdata   ),
 .s_axis_tvalid         (m_axis_cam_out_tvalid  ),
 .s_axis_tready         (m_axis_cam_out_tready  ),
 .s_axis_tlast          (m_axis_cam_out_tlast   ),
 .s_axis_tuser          (m_axis_cam_out_tuser   ),
// Video Out Signals
 .img_hsync             (LCD_hsync_out          ),
 .img_vsync             (LCD_vsync_out          ),
 .img_dvalid            (LCD_dvalid_out         ),
 .img_data              (LCD_data_out_rbg       ),
// Register Interface Signals
 .img_hsize             (LCD_IMG_HSIZE          ),
 .img_vsize             (LCD_IMG_VSIZE          ),
 .hsync_back_porch_len  (LCD_Thbp               ),
 .hsync_front_porch_len (LCD_Thfp               ),
 .hsync_pulse_len       (LCD_Thw                ),
 .vsync_back_porch_len  (LCD_Tvbp               ),
 .vsync_front_porch_len (LCD_Tvfp               ),
 .vsync_pulse_len       (LCD_Tvw                ),
 .sync_polarity         (LCD_SYNC_POL           )
);
/**********************************************************************/
assign LCD_data_out = {LCD_data_out_rbg[8*1+:8], LCD_data_out_rbg[8*0+:8], LCD_data_out_rbg[8*2+:8]};
assign LCD_pclk_out = img_aclk;


endmodule