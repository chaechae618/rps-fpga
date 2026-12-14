/*-------------------------------------------------------------------------
--                                                                         
--   Copyright (c) Libertron Co., LTD. 2020                                
--   ALL RIGHTS RESERVED                                                   
--                                                                         
--   THIS PROGRAM IS THE PROPERTY OF Libertron Co., LTD. AND IS            
--   BEING PROVIDED TO YOU PURSUANT TO A LICENSE AGREEMENT THAT            
--   SETS FORTH CERTAIN TERMS AND CONDITIONS FOR USE OF THIS PROGRAM.      
--   YOU MAY NOT COPY, DISTRIBUTE, USE OR OTHERWISE CREATE DERIVATIVES     
--   OF THIS SOFTWARE EXCEPT AS PROVIDED IN THE LICENSE AGREEMENT.         
-- IP Name       : AXI4-Stream To Video Out Module                         
-- IP Revision   : 1                                                       
-- File Name     : AXIStreamToVideo.v                                      
-- File Revision : 1.0                                                     
-- Date          : 2020/01/28                                              
-- Authors       : Libertron R&D Center                                    
-- IP Revision History                                                     
--                                                                         
--                                                                         
--                                                                         
-------------------------------------------------------------------------*/
`timescale 1ns/ 100ps

module AXIStreamToVideo
#(
parameter IMG_DATA_MAX_WIDTH  =   16 ,
parameter IMG_HSIZE_WIDTH     =   16 ,
parameter IMG_VSIZE_WIDTH     =   16 ,
parameter STR_DATA_WIDTH      =   16
)
(
//----------------------------------------------------------------------------
// System Signals
//----------------------------------------------------------------------------
input  wire                            reg_aclk                      ,
input  wire                            img_aclk                      ,
input  wire                            m_axis_aclk                   ,
input  wire                            m_axis_aresetn                ,
//----------------------------------------------------------------------------
// AXI-Stream In Signals
//----------------------------------------------------------------------------
input  wire [STR_DATA_WIDTH-1:0]       s_axis_tdata                  ,
input  wire                            s_axis_tvalid                 ,
output wire                            s_axis_tready                 ,
input  wire                            s_axis_tlast                  ,
input  wire                            s_axis_tuser                  ,
//----------------------------------------------------------------------------
// Video Out Signals
//----------------------------------------------------------------------------
output reg                             img_hsync                     ,
output reg                             img_vsync                     ,
output reg                             img_dvalid                    ,
output reg  [IMG_DATA_MAX_WIDTH-1:0]   img_data                      ,
//----------------------------------------------------------------------------
// Register Interface Signals
//----------------------------------------------------------------------------
input  wire [IMG_HSIZE_WIDTH-1:0]      img_hsize                     ,
input  wire [IMG_VSIZE_WIDTH-1:0]      img_vsize                     ,
input  wire [IMG_HSIZE_WIDTH-1:0]      hsync_back_porch_len          ,
input  wire [IMG_HSIZE_WIDTH-1:0]      hsync_front_porch_len         ,
input  wire [IMG_HSIZE_WIDTH-1:0]      hsync_pulse_len               ,
input  wire [IMG_VSIZE_WIDTH-1:0]      vsync_back_porch_len          ,
input  wire [IMG_VSIZE_WIDTH-1:0]      vsync_front_porch_len         ,
input  wire [IMG_VSIZE_WIDTH-1:0]      vsync_pulse_len               ,
input  wire [02:0]                     sync_polarity
);


/***********************************************************************
// Parameter Define
***********************************************************************/
// HLine State
localparam H_IDLE          = 6'b00_0001;
localparam H_FRONT_PORCH   = 6'b00_0010;
localparam H_SYNC_PULSE    = 6'b00_0100;
localparam H_BACK_PORCH    = 6'b00_1000;
localparam H_VALID_DATA    = 6'b01_0000;
localparam H_DETECT_SOF    = 6'b10_0000;
// VLine State
localparam V_IDLE          = 6'b00_0001;
localparam V_FRONT_PORCH   = 6'b00_0010;
localparam V_SYNC_PULSE    = 6'b00_0100;
localparam V_BACK_PORCH    = 6'b00_1000;
localparam V_VALID_DATA    = 6'b01_0000;
localparam V_DETECT_SOF    = 6'b10_0000;


/***********************************************************************
// Register Define
***********************************************************************/
// HLine State
reg  [05:0]                      h_cs, h_ns                 ;
// VLine State
reg  [05:0]                      v_cs, v_ns                 ;
// Line Count
reg  [15:0]                      img_hcnt                   ;
reg  [15:0]                      img_vcnt                   ;
// Line Done Control
reg                              hline_done                 ;
reg                              vline_done                 ;
// Video Out
reg                              hsync                      ;
reg                              vsync                      ;
reg                              dvalid                     ;
reg  [STR_DATA_WIDTH-1:0]        dout                       ;
reg                              hsync_dly                  ;
reg                              vsync_dly                  ;
reg                              dvalid_dly                 ;
reg  [STR_DATA_WIDTH-1:0]        dout_dly                   ;


/***********************************************************************
// Wire Define
***********************************************************************/
// CDC Out
wire [IMG_HSIZE_WIDTH-1:0]       cdc_img_hsize              ;
wire [IMG_VSIZE_WIDTH-1:0]       cdc_img_vsize              ;
wire [IMG_HSIZE_WIDTH-1:0]       cdc_hsync_back_porch_len   ;
wire [IMG_HSIZE_WIDTH-1:0]       cdc_hsync_front_porch_len  ;
wire [IMG_HSIZE_WIDTH-1:0]       cdc_hsync_pulse_len        ;
wire [IMG_VSIZE_WIDTH-1:0]       cdc_vsync_back_porch_len   ;
wire [IMG_VSIZE_WIDTH-1:0]       cdc_vsync_front_porch_len  ;
wire [IMG_VSIZE_WIDTH-1:0]       cdc_vsync_pulse_len        ;
wire [02:0]                      cdc_sync_polarity          ;
// Image Signal
wire                             img_aresetn                ;
// FIFO
wire [31:0]                      m_axis_tdata_fifo          ;
wire [STR_DATA_WIDTH-1:0]        m_axis_tdata               ;
wire                             m_axis_tvalid              ;
wire                             m_axis_tready              ;
wire                             m_axis_tlast               ;
wire                             m_axis_tuser               ;
// HLine Count
wire                             hline_cnt_done             ;
// VLine Count
wire                             vline_cnt_done             ;


/***********************************************************************
// Interconnect
***********************************************************************/
// FIFO
assign m_axis_tdata  = m_axis_tdata_fifo[0+:STR_DATA_WIDTH];


/***********************************************************************
// CDC
***********************************************************************/
xpm_cdc_array_single
#(
 .DEST_SYNC_FF    (4                                     ), // DECIMAL; range: 2-10
 .INIT_SYNC_FF    (0                                     ), // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
 .SIM_ASSERT_CHK  (0                                     ), // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
 .SRC_INPUT_REG   (1                                     ), // DECIMAL; 0=do not register input, 1=register input
 .WIDTH           (IMG_HSIZE_WIDTH*4+IMG_VSIZE_WIDTH*4+3 )  // DECIMAL; range: 1-1024
)
reg_cdc_inst
(
 .src_clk   (reg_aclk                                                                                                                                                                                                ),
 .src_in    ({img_hsize, img_vsize, hsync_back_porch_len, hsync_front_porch_len, hsync_pulse_len, vsync_back_porch_len, vsync_front_porch_len, vsync_pulse_len, sync_polarity}                                       ),
 .dest_clk  (img_aclk                                                                                                                                                                                                ),
 .dest_out  ({cdc_img_hsize, cdc_img_vsize, cdc_hsync_back_porch_len, cdc_hsync_front_porch_len, cdc_hsync_pulse_len, cdc_vsync_back_porch_len, cdc_vsync_front_porch_len, cdc_vsync_pulse_len, cdc_sync_polarity}   )
);
/**********************************************************************/
xpm_cdc_sync_rst
#(
 .DEST_SYNC_FF    (4), // DECIMAL; range: 2-10
 .INIT            (1), // DECIMAL; 0=initialize synchronization registers to 0, 1=initialize synchronization registers to 1
 .INIT_SYNC_FF    (0), // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
 .SIM_ASSERT_CHK  (0)  // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
)
xpm_cdc_sync_rst_inst
(
 .src_rst   (m_axis_aresetn   ),
 .dest_clk  (img_aclk         ),
 .dest_rst  (img_aresetn      )
);


/***********************************************************************
// Data FIFO
***********************************************************************/
AXISFIFOForVideo
data_fifo_inst
(
 // Clock & Reset
 .s_aclk                (m_axis_aclk            ),
 .s_aresetn             (m_axis_aresetn         ),
 .m_aclk                (img_aclk               ),
 // FIFO Interface
 // Write
 .s_axis_tdata          (s_axis_tdata           ),
 .s_axis_tvalid         (s_axis_tvalid          ),
 .s_axis_tready         (s_axis_tready          ),
 .s_axis_tlast          (s_axis_tlast           ),
 .s_axis_tuser          (s_axis_tuser           ),
 // Read
 .m_axis_tdata          (m_axis_tdata_fifo      ),
 .m_axis_tvalid         (m_axis_tvalid          ),
 .m_axis_tready         (m_axis_tready          ),
 .m_axis_tlast          (m_axis_tlast           ),
 .m_axis_tuser          (m_axis_tuser           ),
 // FIFO Status
 .wr_rst_busy           (                       ),
 .rd_rst_busy           (                       )
);
/**********************************************************************/
assign m_axis_tready = ((dvalid == 1'b1) && (hline_done == 1'b0) && (vline_done == 1'b0)) || ((h_cs == H_DETECT_SOF) && (v_cs == V_DETECT_SOF) && (m_axis_tuser == 1'b0));


/***********************************************************************
-- HLine Count COM FSM                                                  
***********************************************************************/
always @( * ) begin
   case ( h_cs )
      H_IDLE         :  if (m_axis_tvalid) begin
                           if (!m_axis_tuser) begin
                              h_ns = H_DETECT_SOF;
                           end
                           else begin
                              h_ns = H_FRONT_PORCH;
                           end
                        end
                        else begin  
                           h_ns = H_IDLE;
                        end
      /****************************************************************/
      H_FRONT_PORCH  :  if (hline_cnt_done) begin
                           h_ns = H_SYNC_PULSE;
                        end
                        else begin
                           h_ns = H_FRONT_PORCH;
                        end
      /****************************************************************/
      H_SYNC_PULSE   :  if (hline_cnt_done) begin
                           h_ns = H_BACK_PORCH;
                        end
                        else begin
                           h_ns = H_SYNC_PULSE;
                        end
      /****************************************************************/
      H_BACK_PORCH   :  if (hline_cnt_done) begin
                           h_ns = H_VALID_DATA;
                        end
                        else begin
                           h_ns = H_BACK_PORCH;
                        end
      /****************************************************************/
      H_VALID_DATA   :  if (!m_axis_tvalid) begin
                           h_ns = H_IDLE;
                        end
                        else if (hline_cnt_done) begin
                           if ((v_cs != V_VALID_DATA) && (m_axis_tvalid == 1'b1) && (m_axis_tuser == 1'b0)) begin
                              h_ns = H_DETECT_SOF;
                           end
                           else begin
                              h_ns = H_FRONT_PORCH;
                           end
                        end
                        else begin
                           h_ns = H_VALID_DATA;
                        end
      /****************************************************************/
      H_DETECT_SOF   :  if (m_axis_tvalid & m_axis_tuser) begin
                           h_ns = H_IDLE;
                        end
                        else begin
                           h_ns = H_DETECT_SOF;
                        end
      /****************************************************************/
      default        :  h_ns = H_IDLE;
   endcase
end


/***********************************************************************
-- SEQ FSM                                                              
***********************************************************************/
always @(posedge img_aclk or negedge img_aresetn) begin
   if (!img_aresetn) begin
      h_cs        <= H_IDLE;
      img_hcnt    <= 'd0;
      hline_done  <= 1'b0;
   end
   else begin
      h_cs <= h_ns;
      /****************************************************************/
      // HLine Counter Control
      if (hline_cnt_done) begin
         img_hcnt <= 'd0;
      end
      else if (h_ns == H_IDLE) begin
         img_hcnt <= 'd0;
      end
      else begin
         img_hcnt <= img_hcnt + 1;
      end
      /****************************************************************/
      if (m_axis_tvalid & m_axis_tuser) begin
         // Start Of Frame
         hline_done  <= 1'b0;
      end
      else if (m_axis_tvalid & m_axis_tready & m_axis_tlast) begin
         // End Of Line
         hline_done  <= 1'b1;
      end
      else if ((h_cs == H_SYNC_PULSE) && (hline_cnt_done == 1'b1)) begin
         // 1 Line Done
         hline_done  <= 1'b0;
      end
      else begin
         hline_done  <= hline_done;
      end
   end
end
/**********************************************************************/
assign hline_cnt_done = (h_cs == H_FRONT_PORCH) ? (img_hcnt == cdc_hsync_front_porch_len - 1) :
                        (h_cs == H_SYNC_PULSE ) ? (img_hcnt == cdc_hsync_pulse_len       - 1) :
                        (h_cs == H_BACK_PORCH ) ? (img_hcnt == cdc_hsync_back_porch_len  - 1) :
                        (h_cs == H_VALID_DATA ) ? (img_hcnt == cdc_img_hsize             - 1) : 1'b1;


/***********************************************************************
-- VLine Count COM FSM                                                  
***********************************************************************/
always @( * ) begin
   case ( v_cs )
      V_IDLE         :  if (m_axis_tvalid) begin  
                           if (!m_axis_tuser) begin
                              v_ns = V_DETECT_SOF;
                           end
                           else begin
                              v_ns = V_FRONT_PORCH;
                           end
                        end
                        else begin  
                           v_ns = V_IDLE;
                        end
      /****************************************************************/
      V_FRONT_PORCH  :  if (vline_cnt_done) begin
                           v_ns = V_SYNC_PULSE;
                        end
                        else begin
                           v_ns = V_FRONT_PORCH;
                        end
      /****************************************************************/
      V_SYNC_PULSE   :  if (vline_cnt_done) begin
                           v_ns = V_BACK_PORCH;
                        end
                        else begin
                           v_ns = V_SYNC_PULSE;
                        end
      /****************************************************************/
      V_BACK_PORCH   :  if (vline_cnt_done) begin
                           v_ns = V_VALID_DATA;
                        end
                        else begin
                           v_ns = V_BACK_PORCH;
                        end
      /****************************************************************/
      V_VALID_DATA   :  if (!m_axis_tvalid) begin
                           v_ns = V_IDLE;
                        end
                        else if (vline_cnt_done) begin
                           v_ns = V_IDLE;
                        end
                        else begin
                           v_ns = V_VALID_DATA;
                        end
      /****************************************************************/
      V_DETECT_SOF   :  if (m_axis_tvalid & m_axis_tuser) begin
                           v_ns = V_IDLE;
                        end
                        else begin
                           v_ns = V_DETECT_SOF;
                        end
      /****************************************************************/
      default        :  v_ns = V_IDLE;
   endcase
end


/***********************************************************************
-- SEQ FSM                                                              
***********************************************************************/
always @(posedge img_aclk or negedge img_aresetn) begin
   if (!img_aresetn) begin
      v_cs        <= V_IDLE;
      img_vcnt    <= 'd0;
      vline_done  <= 1'b0;
   end
   else begin
      v_cs <= v_ns;
      /****************************************************************/
      // VLine Counter Control
      if (v_ns == V_IDLE) begin
         img_vcnt    <= 'd0;
      end
      else if (vline_cnt_done) begin
         img_vcnt    <= 'd0;
      end
      else if ((h_cs == H_VALID_DATA) && (hline_cnt_done == 1'b1)) begin
         img_vcnt    <= img_vcnt + 1;
      end
      else begin
         img_vcnt    <= img_vcnt;
      end
      /****************************************************************/
      if ((v_cs == V_SYNC_PULSE) && (vline_cnt_done == 1'b1)) begin
         // Frame End
         vline_done  <= 1'b0;
      end
      else if ((v_cs == V_VALID_DATA) && (vline_cnt_done == 1'b1)) begin
         // 1 Frame Done
         vline_done  <= 1'b1;
      end
      else begin
         vline_done  <= vline_done;
      end
   end
end
/**********************************************************************/
assign vline_cnt_done = (v_cs == V_FRONT_PORCH) ? (img_vcnt == cdc_vsync_front_porch_len) :
                        (v_cs == V_SYNC_PULSE ) ? (img_vcnt == cdc_vsync_pulse_len      ) :
                        (v_cs == V_BACK_PORCH ) ? (img_vcnt == cdc_vsync_back_porch_len ) :
                        (v_cs == V_VALID_DATA ) ? (img_vcnt == cdc_img_vsize            ) : 1'b1;


/***********************************************************************
// Video Out
***********************************************************************/
always @(posedge img_aclk or negedge img_aresetn) begin
   if (!img_aresetn) begin
      hsync       <= 1'b0;
      vsync       <= 1'b0;
      dvalid      <= 1'b0;
      dout        <= 'd0;
      hsync_dly   <= 1'b0;
      vsync_dly   <= 1'b0;
      dvalid_dly  <= 1'b0;
      dout_dly    <= 'd0;
      img_hsync   <= 1'b0;
      img_vsync   <= 1'b0;
      img_dvalid  <= 1'b0;
      img_data    <= 'd0;
   end
   else begin
      hsync       <= (h_ns != H_SYNC_PULSE); // HSync Active Low (default)
      vsync       <= (v_ns != V_SYNC_PULSE); // VSync Active Low (default)
      dvalid      <= ((h_ns == H_VALID_DATA) && (v_ns == V_VALID_DATA));
      dout        <= (m_axis_tready == 1'b1) ? m_axis_tdata : dout;
      /****************************************************************/
      hsync_dly   <= hsync  ;
      vsync_dly   <= vsync  ;
      dvalid_dly  <= dvalid ;
      dout_dly    <= dout;
      /****************************************************************/
      img_hsync   <= hsync_dly  ^ cdc_sync_polarity[0];
      img_vsync   <= vsync_dly  ^ cdc_sync_polarity[1];
      img_dvalid  <= dvalid_dly ^ cdc_sync_polarity[2];
      img_data    <= dout_dly;
   end
end


endmodule