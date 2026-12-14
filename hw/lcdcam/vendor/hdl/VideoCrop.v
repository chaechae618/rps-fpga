/*-------------------------------------------------------------------------
--                                                                         
--   Copyright (c) Libertron Co., LTD. 2023                                
--   ALL RIGHTS RESERVED                                                   
--                                                                         
--   THIS PROGRAM IS THE PROPERTY OF Libertron Co., LTD. AND IS            
--   BEING PROVIDED TO YOU PURSUANT TO A LICENSE AGREEMENT THAT            
--   SETS FORTH CERTAIN TERMS AND CONDITIONS FOR USE OF THIS PROGRAM.      
--   YOU MAY NOT COPY, DISTRIBUTE, USE OR OTHERWISE CREATE DERIVATIVES     
--   OF THIS SOFTWARE EXCEPT AS PROVIDED IN THE LICENSE AGREEMENT.         
-- IP Name       : Video Crop Module                                       
-- IP Revision   : 1                                                       
-- File Name     : VideoCrop.v                                             
-- File Revision : 1.0                                                     
-- Date          : 2023/02/09                                              
-- Authors       : Libertron R&D Center                                    
-- IP Revision History                                                     
--                                                                         
--                                                                         
--                                                                         
-------------------------------------------------------------------------*/
`timescale 1ns/ 100ps

module VideoCrop
#(
parameter IMG_DATA_MAX_WIDTH  =   16 ,
parameter IMG_HSIZE_WIDTH     =   16 ,
parameter IMG_VSIZE_WIDTH     =   16
)
(
//----------------------------------------------------------------------------
// System Signals
//----------------------------------------------------------------------------
input  wire                            reg_aclk             ,
input  wire                            img_aclk             ,
input  wire                            img_aresetn          ,
//----------------------------------------------------------------------------
// Video Input Signals
//----------------------------------------------------------------------------
input  wire                            img_hsync            ,
input  wire                            img_vsync            ,
input  wire                            img_dvalid           ,
input  wire [IMG_DATA_MAX_WIDTH-1:0]   img_data             ,
//----------------------------------------------------------------------------
// Video Output Signals
//----------------------------------------------------------------------------
output wire                            img_out_hsync        ,
output wire                            img_out_vsync        ,
output wire                            img_out_dvalid       ,
output wire [IMG_DATA_MAX_WIDTH-1:0]   img_out_data         ,
//----------------------------------------------------------------------------
// Register Interface Signals
//----------------------------------------------------------------------------
input  wire [IMG_HSIZE_WIDTH-1:0]      img_hsize            ,
input  wire [IMG_VSIZE_WIDTH-1:0]      img_vsize            ,
input  wire [IMG_HSIZE_WIDTH-1:0]      win_pos_x            ,
input  wire [IMG_VSIZE_WIDTH-1:0]      win_pos_y            ,
input  wire [IMG_HSIZE_WIDTH-1:0]      win_len_x            ,
input  wire [IMG_VSIZE_WIDTH-1:0]      win_len_y
);


/***********************************************************************
// Parameter Define
***********************************************************************/


/***********************************************************************
// Register Define
***********************************************************************/
// Register Value Buffer
reg  [IMG_HSIZE_WIDTH-1:0]       buf_img_hsize           ;
reg  [IMG_VSIZE_WIDTH-1:0]       buf_img_vsize           ;
reg  [IMG_HSIZE_WIDTH-1:0]       win_pos_x_start         ;
reg  [IMG_VSIZE_WIDTH-1:0]       win_pos_y_start         ;
reg  [IMG_HSIZE_WIDTH-1:0]       win_pos_x_end           ;
reg  [IMG_VSIZE_WIDTH-1:0]       win_pos_y_end           ;
// Line Count
reg                              hsync_pre               ;
reg  [15:0]                      img_hcnt                ;
reg  [15:0]                      img_vcnt                ;
// Valid Generation
reg                              horz_valid              ;
reg                              vert_valid              ;


/***********************************************************************
// Wire Define
***********************************************************************/
// CDC Out
wire [IMG_HSIZE_WIDTH-1:0]       cdc_img_hsize           ;
wire [IMG_VSIZE_WIDTH-1:0]       cdc_img_vsize           ;
wire [IMG_HSIZE_WIDTH-1:0]       cdc_win_pos_x           ;
wire [IMG_VSIZE_WIDTH-1:0]       cdc_win_pos_y           ;
wire [IMG_HSIZE_WIDTH-1:0]       cdc_win_len_x           ;
wire [IMG_VSIZE_WIDTH-1:0]       cdc_win_len_y           ;
// Line Count
wire                             hcnt_last               ;
wire                             vcnt_last               ;
// Edge Detect
wire                             hsync_r_edge            ;
wire                             hsync_n_edge            ;


/***********************************************************************
// Interconnect
***********************************************************************/
// Sync Edge
assign hsync_r_edge  = ({hsync_pre, img_hsync} == 2'b01);
assign hsync_n_edge  = ({hsync_pre, img_hsync} == 2'b10);


/***********************************************************************
// CDC
***********************************************************************/
xpm_cdc_array_single
#(
 .DEST_SYNC_FF    (4                                  ), // DECIMAL; range: 2-10
 .INIT_SYNC_FF    (0                                  ), // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
 .SIM_ASSERT_CHK  (0                                  ), // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
 .SRC_INPUT_REG   (1                                  ), // DECIMAL; 0=do not register input, 1=register input
 .WIDTH           (IMG_HSIZE_WIDTH*3+IMG_VSIZE_WIDTH*3)  // DECIMAL; range: 1-1024
)
reg_cdc_inst
(
 .src_clk   (reg_aclk                                                                                    ),
 .src_in    ({img_hsize, img_vsize, win_pos_x, win_pos_y, win_len_x, win_len_y}                          ),
 .dest_clk  (img_aclk                                                                                    ),
 .dest_out  ({cdc_img_hsize, cdc_img_vsize, cdc_win_pos_x, cdc_win_pos_y, cdc_win_len_x, cdc_win_len_y}  )
);


/***********************************************************************
// Register Value Buffer
***********************************************************************/
always @(posedge img_aclk or negedge img_aresetn) begin
   if (!img_aresetn) begin
      buf_img_hsize        <= 'd0;
      buf_img_vsize        <= 'd0;
      win_pos_x_start      <= 'd0;
      win_pos_y_start      <= 'd0;
      win_pos_x_end        <= 'd0;
      win_pos_y_end        <= 'd0;
   end
   else begin
      if (!img_vsync) begin
         buf_img_hsize     <= cdc_img_hsize;
         buf_img_vsize     <= cdc_img_vsize;
         win_pos_x_start   <= cdc_win_pos_x;
         win_pos_y_start   <= cdc_win_pos_y;
         win_pos_x_end     <= cdc_win_pos_x + cdc_win_len_x;
         win_pos_y_end     <= cdc_win_pos_y + cdc_win_len_y;
      end
      else begin
         buf_img_hsize     <= buf_img_hsize;
         buf_img_vsize     <= buf_img_vsize;
         win_pos_x_start   <= win_pos_x_start;
         win_pos_y_start   <= win_pos_y_start;
         win_pos_x_end     <= win_pos_x_end;
         win_pos_y_end     <= win_pos_y_end;
      end
   end
end


/***********************************************************************
// Line Count
***********************************************************************/
always @(posedge img_aclk or negedge img_aresetn) begin
   if (!img_aresetn) begin
      hsync_pre   <= 1'b0;
      img_hcnt    <= 'd0;
      img_vcnt    <= 'd0;
   end
   else begin
      hsync_pre   <= img_hsync;
      
      // Horizontal Line Count
      if (img_vsync) begin
         if (img_hsync) begin
            if (img_dvalid) begin
               // Valid Data
               img_hcnt <= img_hcnt + 1;
            end
            else begin
               // Not valid, but HSync is not active
               img_hcnt <= img_hcnt;
            end
         end
         else begin
            // HSync Active
            img_hcnt <= 'd0;
         end
      end
      else begin
         // VSync Active
         img_hcnt    <= 'd0;
      end
      
      // Vertical Line Count
      if (img_vsync) begin
         if ((hsync_n_edge == 1'b1) && (img_hcnt != 'd0)) begin
            // HSync Active
            img_vcnt <= img_vcnt + 1;
         end
         else begin
            img_vcnt <= img_vcnt;
         end
      end
      else begin
         // VSync Active
         img_vcnt    <= 'd0;
      end
   end
end
/**********************************************************************/
assign hcnt_last = (img_hcnt == buf_img_hsize - 1);
assign vcnt_last = (img_vcnt == buf_img_vsize - 1);


/***********************************************************************
// Valid Generation
***********************************************************************/
always @( * ) begin
   horz_valid = (img_hcnt >= win_pos_x_start) && (img_hcnt < win_pos_x_end);
   vert_valid = (img_vcnt >= win_pos_y_start) && (img_vcnt < win_pos_y_end);
end


/***********************************************************************
// Video Out
***********************************************************************/
assign img_out_hsync  = img_hsync;
assign img_out_vsync  = img_vsync;
assign img_out_dvalid = img_dvalid & horz_valid & vert_valid;
assign img_out_data   = img_data;


endmodule