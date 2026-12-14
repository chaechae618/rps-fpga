/*-------------------------------------------------------------------------
--                                                                         
--   Copyright (c) Libertron Co., LTD. 2019                                
--   ALL RIGHTS RESERVED                                                   
--                                                                         
--   THIS PROGRAM IS THE PROPERTY OF Libertron Co., LTD. AND IS            
--   BEING PROVIDED TO YOU PURSUANT TO A LICENSE AGREEMENT THAT            
--   SETS FORTH CERTAIN TERMS AND CONDITIONS FOR USE OF THIS PROGRAM.      
--   YOU MAY NOT COPY, DISTRIBUTE, USE OR OTHERWISE CREATE DERIVATIVES     
--   OF THIS SOFTWARE EXCEPT AS PROVIDED IN THE LICENSE AGREEMENT.         
-- IP Name       : Video In To AXI4-Stream Module                          
-- IP Revision   : 1                                                       
-- File Name     : VideoToAXIStream.v                                      
-- File Revision : 1.0                                                     
-- Date          : 2020/01/21                                              
-- Authors       : Libertron R&D Center                                    
-- IP Revision History                                                     
--                                                                         
--                                                                         
--                                                                         
-------------------------------------------------------------------------*/
`timescale 1ns/ 100ps

module VideoToAXIStream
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
input  wire                            reg_aclk             ,
input  wire                            img_aclk             ,
input  wire                            m_axis_aclk          ,
input  wire                            m_axis_aresetn       ,
//----------------------------------------------------------------------------
// IS Input Signals
//----------------------------------------------------------------------------
input  wire                            img_hsync            ,
input  wire                            img_vsync            ,
input  wire                            img_dvalid           ,
input  wire [IMG_DATA_MAX_WIDTH-1:0]   img_data             ,
//----------------------------------------------------------------------------
// AXI-Stream Output Signals
//----------------------------------------------------------------------------
output wire [STR_DATA_WIDTH-1:0]       m_axis_tdata         ,
output wire                            m_axis_tvalid        ,
input  wire                            m_axis_tready        ,
output wire                            m_axis_tlast         ,
output wire                            m_axis_tuser         ,
//----------------------------------------------------------------------------
// Register Interface Signals
//----------------------------------------------------------------------------
input  wire [IMG_HSIZE_WIDTH-1:0]      img_hsize            ,
input  wire [IMG_VSIZE_WIDTH-1:0]      img_vsize            ,
output wire                            recv_done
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
// Line Count
reg                              hsync_pre               ;
reg  [15:0]                      img_hcnt                ;
reg  [15:0]                      img_vcnt                ;
// Image Info Signal
reg  [STR_DATA_WIDTH-1:0]        tdata                   ;
reg                              tvalid                  ;
reg                              sof                     ;
reg                              eol                     ;
reg  [STR_DATA_WIDTH-1:0]        tdata_dly               ;
reg                              tvalid_dly              ;
reg                              sof_dly                 ;
reg                              eol_dly                 ;
reg                              tlast_done              ;
// Receive Done Gen.
reg  [03:0]                      recv_done_dly_cnt       ;
reg                              recv_done_gen           ;


/***********************************************************************
// Wire Define
***********************************************************************/
// CDC Out
wire [IMG_HSIZE_WIDTH-1:0]       cdc_img_hsize           ;
wire [IMG_VSIZE_WIDTH-1:0]       cdc_img_vsize           ;
// Image Signal
wire                             img_aresetn             ;
// Line Count
wire                             hcnt_last               ;
wire                             vcnt_last               ;
// Edge Detect
wire                             hsync_r_edge            ;
wire                             hsync_n_edge            ;
// Data FIFO
wire [STR_DATA_WIDTH-1:0]        s_axis_tdata            ;
wire                             s_axis_tvalid           ;
wire                             s_axis_tready           ;
wire                             s_axis_tlast            ;
wire                             s_axis_tuser            ;
wire [31:0]                      m_axis_tdata_fifo       ;


/***********************************************************************
// Interconnect
***********************************************************************/
// Sync Edge
assign hsync_r_edge  = ({hsync_pre, img_hsync} == 2'b01);
assign hsync_n_edge  = ({hsync_pre, img_hsync} == 2'b10);
// FIFO
assign m_axis_tdata  = m_axis_tdata_fifo[0+:STR_DATA_WIDTH];


/***********************************************************************
// CDC
***********************************************************************/
xpm_cdc_array_single
#(
 .DEST_SYNC_FF    (4                               ), // DECIMAL; range: 2-10
 .INIT_SYNC_FF    (0                               ), // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
 .SIM_ASSERT_CHK  (0                               ), // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
 .SRC_INPUT_REG   (1                               ), // DECIMAL; 0=do not register input, 1=register input
 .WIDTH           (IMG_HSIZE_WIDTH+IMG_VSIZE_WIDTH )  // DECIMAL; range: 1-1024
)
reg_cdc_inst
(
 .src_clk   (reg_aclk                        ),
 .src_in    ({img_hsize, img_vsize}          ),
 .dest_clk  (img_aclk                        ),
 .dest_out  ({cdc_img_hsize, cdc_img_vsize}  )
);

xpm_cdc_sync_rst
#(
 .DEST_SYNC_FF    (4), // DECIMAL; range: 2-10
 .INIT            (1), // DECIMAL; 0=initialize synchronization registers to 0, 1=initialize synchronization registers to 1
 .INIT_SYNC_FF    (0), // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
 .SIM_ASSERT_CHK  (0)  // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
)
img_aresetn_inst
(
 .src_rst   (m_axis_aresetn   ),
 .dest_clk  (img_aclk         ),
 .dest_rst  (img_aresetn      )
);

xpm_cdc_sync_rst
#(
 .DEST_SYNC_FF    (4), // DECIMAL; range: 2-10
 .INIT            (1), // DECIMAL; 0=initialize synchronization registers to 0, 1=initialize synchronization registers to 1
 .INIT_SYNC_FF    (0), // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
 .SIM_ASSERT_CHK  (0)  // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
)
recv_done_inst
(
 .src_rst   (recv_done_gen    ),
 .dest_clk  (reg_aclk         ),
 .dest_rst  (recv_done        )
);


/***********************************************************************
// Register Value Buffer
***********************************************************************/
always @(posedge img_aclk or negedge img_aresetn) begin
   if (!img_aresetn) begin
      buf_img_hsize     <= 'd0;
      buf_img_vsize     <= 'd0;
   end
   else begin
      if (!img_vsync) begin
         buf_img_hsize  <= cdc_img_hsize;
         buf_img_vsize  <= cdc_img_vsize;
      end
      else begin
         buf_img_hsize  <= buf_img_hsize;
         buf_img_vsize  <= buf_img_vsize;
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
// Stream Out
***********************************************************************/
always @(posedge img_aclk or negedge img_aresetn) begin
   if (!img_aresetn) begin
      tlast_done  <= 1'b0;
      tdata       <= 'd0;
      tvalid      <= 1'b0;
      sof         <= 1'b0;
      eol         <= 1'b0;
      tdata_dly   <= 'd0;
      tvalid_dly  <= 1'b0;
      sof_dly     <= 1'b0;
      eol_dly     <= 1'b0;
   end
   else begin
      tlast_done  <= (hsync_r_edge  == 1'b1) ? 1'b0 :
                     (hcnt_last     == 1'b1) ? 1'b1 : tlast_done;

      // Image Info Signal Gen.
      tdata       <= img_data;
      tvalid      <= ((img_hsync == 1'b1) && (img_vsync == 1'b1) && (img_dvalid == 1'b1) && (img_hcnt <= buf_img_hsize - 1) && (img_vcnt <= buf_img_vsize - 1));
      sof         <= ((img_hcnt == 16'd0) && (img_vcnt == 16'd0)) ? 1'b1 :
                     (tvalid == 1'b1)                             ? 1'b0 : sof;
      eol         <= hcnt_last;
      // Signal Delay
      tdata_dly   <= tdata                                                                                           ;
      tvalid_dly  <= tvalid | ((~tlast_done & hsync_n_edge) && (img_hcnt != 'd0) && (img_vcnt <= buf_img_vsize - 1)) ;
      sof_dly     <= sof                                                                                             ;
      eol_dly     <= eol | ((~tlast_done & hsync_n_edge) && (img_hcnt != 'd0) && (img_vcnt <= buf_img_vsize - 1))    ;
   end
end
/**********************************************************************/
assign s_axis_tdata  = tdata_dly ;
assign s_axis_tvalid = tvalid_dly;
assign s_axis_tlast  = eol_dly   ;
assign s_axis_tuser  = sof_dly   ;


/***********************************************************************
// Receive Done Signal Gen.
***********************************************************************/
always @(posedge img_aclk or negedge img_aresetn) begin
   if (!img_aresetn) begin
      recv_done_dly_cnt       <= 'd0;
      recv_done_gen           <= 1'b0;
   end
   else begin
      if (hcnt_last & vcnt_last) begin
         recv_done_dly_cnt    <= 'd1;
         recv_done_gen        <= 1'b1;
      end
      else if (recv_done_dly_cnt != 'd0) begin
         recv_done_dly_cnt    <= recv_done_dly_cnt + 1;
         recv_done_gen        <= 1'b1;
      end
      else begin
         recv_done_dly_cnt    <= 'd0;
         recv_done_gen        <= 1'b0;
      end
   end
end


/***********************************************************************
// Data Out FIFO
***********************************************************************/
AXISFIFOForVideo
data_fifo_inst
(
 // Clock & Reset
 .s_aclk                (img_aclk               ),
 .s_aresetn             (img_aresetn            ),
 .m_aclk                (m_axis_aclk            ),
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


endmodule