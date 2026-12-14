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
-- IP Name       : AXI-Stream Video Generation Module                      
-- IP Revision   : 1                                                       
-- File Name     : AXISVideoGen.v                                          
-- File Revision : 1.0                                                     
-- Date          : 2020/02/05                                              
-- Authors       : Libertron R&D Center                                    
-- IP Revision History                                                     
--                                                                         
--                                                                         
--                                                                         
-------------------------------------------------------------------------*/
`timescale 1ns/ 100ps

module AXISVideoGen
#(
parameter IMG_HSIZE_WIDTH     =   16 ,
parameter IMG_VSIZE_WIDTH     =   16 ,
parameter STR_DATA_WIDTH      =   16
)
(
//----------------------------------------------------------------------------
// System Signals
//----------------------------------------------------------------------------
input  wire                            reg_aclk             ,
input  wire                            m_axis_aclk          ,
input  wire                            m_axis_aresetn       ,
//----------------------------------------------------------------------------
// AXI-Stream Main Out Signals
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
input  wire                            mix_paten            ,
input  wire [03:0]                     mix_patsel           ,
input  wire [23:0]                     mix_bgcolor
);


/***********************************************************************
// Parameter Define
***********************************************************************/


/***********************************************************************
// Register Define
***********************************************************************/
// Line Count
reg  [IMG_HSIZE_WIDTH-1:0]       img_hcnt          ;
reg  [IMG_VSIZE_WIDTH-1:0]       img_vcnt          ;
// Image Data Generation Signal
reg  [07:0]                      r_out             ;
reg  [07:0]                      g_out             ;
reg  [07:0]                      b_out             ;


/***********************************************************************
// Wire Define
***********************************************************************/
// CDC Out
wire [IMG_HSIZE_WIDTH-1:0]       cdc_img_hsize     ;
wire [IMG_VSIZE_WIDTH-1:0]       cdc_img_vsize     ;
wire                             cdc_mix_paten     ;
wire [03:0]                      cdc_mix_patsel    ;
wire [23:0]                      cdc_mix_bgcolor   ;
// Image Control
wire                             img_hcnt_last     ;
wire                             img_vcnt_last     ;
// Image FIFO
wire [STR_DATA_WIDTH-1:0]        s_axis_tdata      ;
wire                             s_axis_tvalid     ;
wire                             s_axis_tready     ;
wire                             s_axis_tlast      ;
wire                             s_axis_tuser      ;
wire [31:0]                      m_axis_tdata_fifo ;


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
 .DEST_SYNC_FF    (4                                        ), // DECIMAL; range: 2-10
 .INIT_SYNC_FF    (0                                        ), // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
 .SIM_ASSERT_CHK  (0                                        ), // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
 .SRC_INPUT_REG   (1                                        ), // DECIMAL; 0=do not register input, 1=register input
 .WIDTH           (24+4+1+IMG_VSIZE_WIDTH+IMG_HSIZE_WIDTH   )  // DECIMAL; range: 1-1024
)
reg_cdc_inst
(
 .src_clk   (reg_aclk                                                                        ),
 .src_in    ({mix_bgcolor, mix_patsel, mix_paten, img_vsize, img_hsize}                      ),
 .dest_clk  (m_axis_aclk                                                                     ),
 .dest_out  ({cdc_mix_bgcolor, cdc_mix_patsel, cdc_mix_paten, cdc_img_vsize, cdc_img_hsize}  )
);


/***********************************************************************
-- Line Count
***********************************************************************/
always @(posedge m_axis_aclk or negedge m_axis_aresetn) begin
   if (!m_axis_aresetn) begin
      img_hcnt       <= 'd0;
      img_vcnt       <= 'd0;
   end
   else begin
      if (!cdc_mix_paten) begin
         img_hcnt    <= 'd0;
      end
      else if (s_axis_tready) begin
         img_hcnt    <= (img_hcnt_last == 1'b1) ? 'd0 : (img_hcnt + 1);
      end
      else begin
         img_hcnt    <= img_hcnt;
      end
      
      if (!cdc_mix_paten) begin
         img_vcnt    <= 'd0;
      end
      else if (s_axis_tready) begin
         if (img_hcnt_last) begin
            img_vcnt <= (img_vcnt_last == 1'b1) ? 'd0 : (img_vcnt + 1);
         end
         else begin
            img_vcnt <= img_vcnt;
         end
      end
      else begin
         img_vcnt    <= img_vcnt;
      end
   end
end
/**********************************************************************/
assign img_hcnt_last = (img_hcnt == cdc_img_hsize-1) ? 1'b1 : 1'b0;
assign img_vcnt_last = (img_vcnt == cdc_img_vsize-1) ? 1'b1 : 1'b0;


/***********************************************************************
// Image Data Generation
***********************************************************************/
always @(posedge m_axis_aclk or negedge m_axis_aresetn) begin
   if (!m_axis_aresetn) begin
      r_out    <= 'd0;
      g_out    <= 'd0;
      b_out    <= 'd0;
   end
   else begin
      case (cdc_mix_patsel) 
         // External Input Background Color
         4'd0 : begin r_out = cdc_mix_bgcolor[23:16];  g_out = cdc_mix_bgcolor[15:8];   b_out = cdc_mix_bgcolor[7:0]; end
         // RED Pattern
         4'd1 : begin r_out = 'd255;   g_out = 'd0;      b_out = 'd0;   end
         // GREEN Pattern
         4'd2 : begin r_out = 'd0;     g_out = 'd255;    b_out = 'd0;    end
         // BLUE Pattern
         4'd3 : begin r_out = 'd0;     g_out = 'd0;      b_out = 'd255;   end
         // White Pattern
         4'd4 : begin r_out = 'd255;   g_out = 'd255;    b_out = 'd255;   end
         // Black Pattern
         4'd5 : begin r_out = 'd0;     g_out = 'd0;      b_out = 'd0;   end
         // Column Color Bar Pattern
         4'd6 : begin
                    if (img_hcnt < (cdc_img_hsize>>2)*1) begin
                        r_out = 'd255;   g_out = 'd0;      b_out = 'd0;
                    end
                    else if (img_hcnt >= (cdc_img_hsize>>2)*1 && img_hcnt < (cdc_img_hsize>>2)*2) begin
                        r_out = 'd0;     g_out = 'd255;    b_out = 'd0;
                    end
                    else if (img_hcnt >= (cdc_img_hsize>>2)*2 && img_hcnt < (cdc_img_hsize>>2)*3) begin
                        r_out = 'd0;     g_out = 'd0;      b_out = 'd255;
                    end         
                    else if (img_hcnt >= (cdc_img_hsize>>2)*3 && img_hcnt < (cdc_img_hsize>>2)*4) begin
                        r_out = 'd255;   g_out = 'd255;    b_out = 'd255;
                    end
                    else begin
                        r_out = 'd0;     g_out = 'd0;      b_out = 'd0;
                    end
                end           
         // Row Color Bar Pattern
         4'd7 : begin
                    if (img_vcnt < (cdc_img_vsize>>2)*1) begin
                        r_out = 'd255;   g_out = 'd0;      b_out = 'd0;
                    end
                    else if (img_vcnt >= (cdc_img_vsize>>2)*1 && img_vcnt < (cdc_img_vsize>>2)*2) begin
                        r_out = 'd0;     g_out = 'd255;    b_out = 'd0;
                    end
                    else if (img_vcnt >= (cdc_img_vsize>>2)*2 && img_vcnt < (cdc_img_vsize>>2)*3) begin
                        r_out = 'd0;     g_out = 'd0;      b_out = 'd255;
                    end         
                    else if (img_vcnt >= (cdc_img_vsize>>2)*3 && img_vcnt < (cdc_img_vsize>>2)*4) begin
                        r_out = 'd255;   g_out = 'd255;    b_out = 'd255;
                    end
                    else begin
                        r_out = 'd0;     g_out = 'd0;      b_out = 'd0;
                    end
                end
         // Horizontal Gradation
         4'd8 : begin r_out = img_hcnt[7:0]; g_out = img_hcnt[7:0]; b_out = img_hcnt[7:0]; end
         // Vertical Gradation
         4'd9 : begin r_out = img_vcnt[7:0]; g_out = img_vcnt[7:0]; b_out = img_vcnt[7:0]; end
         default : begin r_out = 'd255;   g_out = 'd255;   b_out = 'd255;  end
      endcase
   end
end
/**********************************************************************/
assign s_axis_tdata  = {r_out, g_out, b_out};


/***********************************************************************
// Image Sync Generation
***********************************************************************/
assign s_axis_tvalid = cdc_mix_paten;
assign s_axis_tlast  = img_hcnt_last;
assign s_axis_tuser  = ((img_hcnt == 'd0) && (img_vcnt == 'd0));


/***********************************************************************
// Image FIFO
***********************************************************************/
AXISFIFOForVideo
data_fifo_inst
(
 // Clock & Reset
 .s_aclk                (m_axis_aclk            ),
 .s_aresetn             (m_axis_aresetn         ),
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