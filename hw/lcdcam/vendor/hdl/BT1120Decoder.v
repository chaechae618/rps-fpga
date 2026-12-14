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
-- IP Name       : BT.1120 Decoder Module                                  
-- IP Revision   : 1                                                       
-- File Name     : BT1120Decoder.v                                         
-- File Revision : 1.0                                                     
-- Date          : 2020/03/19                                              
-- Authors       : Libertron R&D Center                                    
-- IP Revision History                                                     
--                                                                         
--                                                                         
--                                                                         
-------------------------------------------------------------------------*/
`timescale 1ns/ 100ps

module BT1120Decoder
#(
parameter MAX_WIDTH     =   16
)
(
//----------------------------------------------------------------------------
// System Signals
//----------------------------------------------------------------------------
input  wire                   reg_aclk          ,
input  wire                   img_aclk          ,
input  wire                   img_aresetn       ,
//----------------------------------------------------------------------------
// BT.1120 Input Signals
//----------------------------------------------------------------------------
input  wire [16-1:0]          bt1120_data       ,
input  wire                   bt1120_hsync      ,
input  wire                   bt1120_vsync      ,
input  wire                   bt1120_dvalid     ,
//----------------------------------------------------------------------------
// AXI-Stream Output Signals
//----------------------------------------------------------------------------
output wire [16-1:0]          img_data          ,
output wire                   img_hsync         ,
output wire                   img_vsync         ,
output wire                   img_dvalid        ,
output wire                   img_field         ,
//----------------------------------------------------------------------------
// Register Interface Signals
//----------------------------------------------------------------------------
input  wire                   decoder_en        ,
input  wire [0:0]             dec_bit_mode
);


/***********************************************************************
// Parameter Define
***********************************************************************/
// Bit Mode
localparam BIT_8_MODE      = 0;
localparam BIT_16_MODE     = 1;
// Data Buffer
localparam DATA_BUF_LEN    = 5;
localparam MAX_CODE_LEN    = 8;
// Sync Code
localparam SYNC_8B_CODE_0  = 8'hFF;
localparam SYNC_8B_CODE_1  = 8'h00;
localparam SYNC_8B_CODE_2  = 8'h00;
localparam SYNC_CODE_0     = 16'hFFFF;
localparam SYNC_CODE_1     = 16'h0000;
localparam SYNC_CODE_2     = 16'h0000;
localparam SYNC_CODE_CONST = 9-2;
localparam SYNC_CODE_FIELD = 8-2;
localparam SYNC_CODE_VBLK  = 7-2;
localparam SYNC_CODE_HBLK  = 6-2;


/***********************************************************************
// Register Define
***********************************************************************/
// Data Buffer
reg  [MAX_WIDTH*DATA_BUF_LEN-1:0]      data_buf                ;
reg  [DATA_BUF_LEN*2-1:0]              data_img_valid          ;
reg  [DATA_BUF_LEN*2-1:0]              data_code_valid         ;
// Data Out
reg  [MAX_WIDTH-1:0]                   dout                    ;
reg                                    hsync                   ;
reg                                    vsync                   ;
reg                                    dvalid                  ;
reg                                    field                   ;


/***********************************************************************
// Wire Define
***********************************************************************/
// CDC Out
wire                                   cdc_decoder_en          ;
wire [0:0]                             cdc_dec_bit_mode        ;
// Padding
wire [3:0]                             img_8b_mask             ;
wire [3:0]                             img_16b_mask            ;
wire [7:0]                             code_8b_mask            ;
wire [7:0]                             code_16b_mask           ;
// Data Out
wire [MAX_WIDTH-1:0]                   pipe_dout               ;


/***********************************************************************
// Interconnect
***********************************************************************/


/***********************************************************************
// CDC
***********************************************************************/
xpm_cdc_array_single
#(
 .DEST_SYNC_FF    (4                            ), // DECIMAL; range: 2-10
 .INIT_SYNC_FF    (0                            ), // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
 .SIM_ASSERT_CHK  (0                            ), // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
 .SRC_INPUT_REG   (1                            ), // DECIMAL; 0=do not register input, 1=register input
 .WIDTH           (1+1                          )  // DECIMAL; range: 1-1024
)
reg_cdc_inst
(
 .src_clk   (reg_aclk                           ),
 .src_in    ({dec_bit_mode, decoder_en}         ),
 .dest_clk  (img_aclk                           ),
 .dest_out  ({cdc_dec_bit_mode, cdc_decoder_en} )
);


/***********************************************************************
// Line Count
***********************************************************************/
always @(posedge img_aclk or negedge img_aresetn) begin
   if (!img_aresetn) begin
      data_buf                <= 'd0;
      data_img_valid          <= 'd0;
      data_code_valid         <= 'd0;
   end
   else begin
      // Data Buffer use Shift Register
      if (cdc_dec_bit_mode == BIT_8_MODE) begin
         data_buf             <= {data_buf, bt1120_data[0+:8]};
      end
      else if (cdc_dec_bit_mode == BIT_16_MODE) begin
         data_buf             <= {data_buf, bt1120_data[0+:MAX_WIDTH]};
      end
      else begin
         data_buf             <= {data_buf, bt1120_data[0+:8]};
      end
      /**********************************************************************/
      if (cdc_dec_bit_mode == BIT_8_MODE) begin
         // Replace Valid Signal
         if (data_buf[0+:8*3] == {SYNC_8B_CODE_0, SYNC_8B_CODE_1, SYNC_8B_CODE_2}) begin
            data_img_valid    <= (data_img_valid  << 1) & {16'hFFFF, img_8b_mask};
            data_code_valid   <= (data_code_valid << 1) | {16'h0000, code_8b_mask};
         end
         // Next Data Reception
         else begin
            data_img_valid    <= (data_code_valid[0] == 1'b1) ? {data_img_valid, 1'b1} : 
                                 (data_img_valid[0]  == 1'b1) ? {data_img_valid, 1'b0} : {data_img_valid, 1'b1};
            data_code_valid   <= {data_code_valid, 1'b0};
         end
      end
      else if (cdc_dec_bit_mode == BIT_16_MODE) begin
         // Replace Valid Signal
         if (data_buf[0+:16*3] == {SYNC_CODE_0, SYNC_CODE_1, SYNC_CODE_2}) begin
            data_img_valid    <= (data_img_valid  << 2) & {16'hFFFF, img_16b_mask};
            data_code_valid   <= (data_code_valid << 2) | {16'h0000, code_16b_mask};
         end
         // Next Data Reception
         else begin
            data_img_valid    <= {data_img_valid, 2'b11};
            data_code_valid   <= {data_code_valid, 2'b00};
         end
      end
      else begin
         // Never use
         data_img_valid    <= 'd0;
         data_code_valid   <= 'd0;
      end
   end
end
/**********************************************************************/
assign img_8b_mask   = 4'b0000;
assign code_8b_mask  = 4'b0001;
assign img_16b_mask  = 8'b0000_0000;
assign code_16b_mask = 8'b0000_0011;


/***********************************************************************
// Data Out
***********************************************************************/
always @(posedge img_aclk or negedge img_aresetn) begin
   if (!img_aresetn) begin
      dout           <= 'd0;
      hsync          <= 1'b0;
      vsync          <= 1'b0;
      dvalid         <= 1'b0;
      field          <= 1'b0;
   end
   else begin
      if (cdc_decoder_en) begin
         if (cdc_dec_bit_mode == BIT_8_MODE) begin
            dout     <= pipe_dout;
            hsync    <= (data_code_valid[DATA_BUF_LEN*2-1] == 1'b1) ? ~pipe_dout[SYNC_CODE_HBLK+8] : hsync;
            vsync    <= (data_code_valid[DATA_BUF_LEN*2-1] == 1'b1) ? ~pipe_dout[SYNC_CODE_VBLK+8] : vsync;
            dvalid   <= data_img_valid[DATA_BUF_LEN*2-1];
            field    <= (data_code_valid[DATA_BUF_LEN*2-1] == 1'b1) ? pipe_dout[SYNC_CODE_FIELD+8] : field;
         end
         else if (cdc_dec_bit_mode == BIT_16_MODE) begin
            dout     <= pipe_dout;
            hsync    <= (data_code_valid[DATA_BUF_LEN*2-1] == 1'b1) ? ~pipe_dout[SYNC_CODE_HBLK] : hsync;
            vsync    <= (data_code_valid[DATA_BUF_LEN*2-1] == 1'b1) ? ~pipe_dout[SYNC_CODE_VBLK] : vsync;
            dvalid   <= data_img_valid[DATA_BUF_LEN*2-1];
            field    <= (data_code_valid[DATA_BUF_LEN*2-1] == 1'b1) ? pipe_dout[SYNC_CODE_FIELD] : field;
         end
         else begin
            dout     <= pipe_dout;
            hsync    <= (data_code_valid[DATA_BUF_LEN*2-1] == 1'b1) ? ~pipe_dout[SYNC_CODE_HBLK+8] : hsync;
            vsync    <= (data_code_valid[DATA_BUF_LEN*2-1] == 1'b1) ? ~pipe_dout[SYNC_CODE_VBLK+8] : vsync;
            dvalid   <= data_img_valid[DATA_BUF_LEN*2-1];
            field    <= (data_code_valid[DATA_BUF_LEN*2-1] == 1'b1) ? pipe_dout[SYNC_CODE_FIELD+8] : field;
         end
      end
      else begin
         dout        <= bt1120_data;
         hsync       <= bt1120_hsync;
         vsync       <= bt1120_vsync;
         dvalid      <= bt1120_dvalid;
         field       <= 1'b0;
      end
   end
end
/**********************************************************************/
assign pipe_dout  = data_buf[MAX_WIDTH*(DATA_BUF_LEN-1)+:MAX_WIDTH];
assign img_data   = dout;
assign img_hsync  = hsync;
assign img_vsync  = vsync;
assign img_dvalid = dvalid & hsync & vsync;
assign img_field  = field;


endmodule