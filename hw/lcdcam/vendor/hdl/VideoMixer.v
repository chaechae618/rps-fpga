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
-- IP Name       : Video Mixer Module                                      
-- IP Revision   : 1                                                       
-- File Name     : VideoMixer.v                                            
-- File Revision : 1.0                                                     
-- Date          : 2023/02/09                                              
-- Authors       : Libertron R&D Center                                    
-- IP Revision History                                                     
--                                                                         
--                                                                         
--                                                                         
-------------------------------------------------------------------------*/
`timescale 1ns/ 100ps

module VideoMixer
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
// AXI-Stream Main In Signals
//----------------------------------------------------------------------------
(* mark_debug = "true" *)input  wire [STR_DATA_WIDTH-1:0]       s_axis_tdata         ,
(* mark_debug = "true" *)input  wire                            s_axis_tvalid        ,
(* mark_debug = "true" *)output reg                             s_axis_tready        ,
(* mark_debug = "true" *)input  wire                            s_axis_tlast         ,
(* mark_debug = "true" *)input  wire                            s_axis_tuser         ,
//----------------------------------------------------------------------------
// AXI-Stream Overlay In Signals
//----------------------------------------------------------------------------
(* mark_debug = "true" *)input  wire [STR_DATA_WIDTH-1:0]       ovr_axis_tdata       ,
(* mark_debug = "true" *)input  wire                            ovr_axis_tvalid      ,
(* mark_debug = "true" *)output reg                             ovr_axis_tready      ,
(* mark_debug = "true" *)input  wire                            ovr_axis_tlast       ,
(* mark_debug = "true" *)input  wire                            ovr_axis_tuser       ,
//----------------------------------------------------------------------------
// AXI-Stream Main Out Signals
//----------------------------------------------------------------------------
output wire [STR_DATA_WIDTH-1:0]       m_axis_tdata         ,
output wire                            m_axis_tvalid        ,
(* mark_debug = "true" *)input  wire                            m_axis_tready        ,
output wire                            m_axis_tlast         ,
output wire                            m_axis_tuser         ,
//----------------------------------------------------------------------------
// Register Interface Signals
//----------------------------------------------------------------------------
input  wire                            mix_en               ,
input  wire [STR_DATA_WIDTH-1:0]       mix_colorkey
);


/***********************************************************************
// Parameter Define
***********************************************************************/
// Mixer State
localparam IDLE            = 'd1 << 00;
localparam DETECT_SOF      = 'd1 << 01;
localparam FLUSH_MAIN      = 'd1 << 02;
localparam FLUSH_OVR       = 'd1 << 03;
localparam MIX_OUT         = 'd1 << 04;
localparam CHANGE_MODE     = 'd1 << 05;
localparam FSM_WIDTH       = 6;


/***********************************************************************
// Register Define
***********************************************************************/
// HLine State
(* mark_debug = "true" *)reg  [FSM_WIDTH-1:0]             cs, ns            ;
// Register Value
(* mark_debug = "true" *)reg                              mix_en_buf        ;
(* mark_debug = "true" *)reg                              reg_val_changed   ;
// Blend & Data Out
(* mark_debug = "true" *)reg  [STR_DATA_WIDTH-1:0]        tdata             ;
(* mark_debug = "true" *)reg                              tvalid            ;
(* mark_debug = "true" *)reg                              tlast             ;
(* mark_debug = "true" *)reg                              tuser             ;


/***********************************************************************
// Wire Define
***********************************************************************/
// CDC
wire                             cdc_mix_en        ;
wire [STR_DATA_WIDTH-1:0]        cdc_mix_colorkey  ;


/***********************************************************************
// Interconnect
***********************************************************************/


/***********************************************************************
// CDC
***********************************************************************/
xpm_cdc_array_single
#(
 .DEST_SYNC_FF    (4                         ), // DECIMAL; range: 2-10
 .INIT_SYNC_FF    (0                         ), // DECIMAL; 0=disable simulation init values, 1=enable simulation init values
 .SIM_ASSERT_CHK  (0                         ), // DECIMAL; 0=disable simulation messages, 1=enable simulation messages
 .SRC_INPUT_REG   (1                         ), // DECIMAL; 0=do not register input, 1=register input
 .WIDTH           (STR_DATA_WIDTH+1          )  // DECIMAL; range: 1-1024
)
reg_cdc_inst
(
 .src_clk   (reg_aclk                        ),
 .src_in    ({mix_colorkey, mix_en}          ),
 .dest_clk  (m_axis_aclk                     ),
 .dest_out  ({cdc_mix_colorkey, cdc_mix_en}  )
);

//Video Mixer Revision
//
//- Overlay와 Video Input을 Sync를 맞춰서 출력
//- Mixer enable이 0이 되면 Overlay 쪽 FIFO가 tuser가 1이 되기 직전까지 데이터가 소모되도록
//- Data 및 Control Signal이 조합회로가 되지 않고 순차 회로로 구성되도록

/***********************************************************************
-- HLine Count COM FSM                                                  
***********************************************************************/
always @( * ) begin
   case ( cs )
      IDLE           :  if (s_axis_tvalid) begin
                           ns = DETECT_SOF;
                        end
                        else begin  
                           ns = IDLE;
                        end
      /****************************************************************/
      DETECT_SOF     :  if (mix_en_buf) begin
                           if (s_axis_tvalid & s_axis_tuser & ovr_axis_tvalid & ovr_axis_tuser == 1'b1) begin
                              ns = MIX_OUT;
                           end
                           else if (s_axis_tvalid & s_axis_tuser == 1'b1) begin
                              ns = FLUSH_OVR;
                           end
                           else if (ovr_axis_tvalid & ovr_axis_tuser == 1'b1) begin
                              ns = FLUSH_MAIN;
                           end
                           else begin
                              ns = DETECT_SOF;
                           end
                        end
                        else begin
                           if (s_axis_tvalid & s_axis_tuser == 1'b1) begin
                              ns = MIX_OUT;
                           end
                           else begin
                              ns = DETECT_SOF;
                           end
                        end
      /****************************************************************/
      FLUSH_MAIN     :  if (s_axis_tvalid & s_axis_tuser == 1'b1) begin
                           ns = MIX_OUT;
                        end
                        else begin
                           ns = FLUSH_MAIN;
                        end
      /****************************************************************/
      FLUSH_OVR      :  if (ovr_axis_tvalid & ovr_axis_tuser == 1'b1) begin
                           ns = MIX_OUT;
                        end
                        else begin
                           ns = FLUSH_OVR;
                        end
      /****************************************************************/
      MIX_OUT        :  if (reg_val_changed) begin
                           ns = CHANGE_MODE;
                        end
                        else begin
                           ns = MIX_OUT;
                        end
      /****************************************************************/
      CHANGE_MODE    :  ns = DETECT_SOF;
      /****************************************************************/
      default        :  ns = IDLE;
   endcase
end


/***********************************************************************
-- SEQ FSM                                                              
***********************************************************************/
always @(posedge m_axis_aclk or negedge m_axis_aresetn) begin
   if (!m_axis_aresetn) begin
      cs <= IDLE;
   end
   else begin
      cs <= ns;
      /****************************************************************/
   end
end


/***********************************************************************
-- Register Value                                                       
***********************************************************************/
always @(posedge m_axis_aclk or negedge m_axis_aresetn) begin
   if (!m_axis_aresetn) begin
      mix_en_buf        <= 1'b0;
      reg_val_changed   <= 1'b0;
   end
   else begin
      mix_en_buf        <= cdc_mix_en;
      reg_val_changed   <= (cdc_mix_en != mix_en_buf           ) ? 1'b1 :
                           ((ns == IDLE) || (ns == CHANGE_MODE)) ? 1'b0 : reg_val_changed;
   end
end


/***********************************************************************
// AXI-Stream Input Control
***********************************************************************/
always @( * ) begin
   s_axis_tready   = 1'b0;
   ovr_axis_tready = 1'b0;

   if (mix_en_buf) begin
      case ( cs )
         DETECT_SOF  :  begin s_axis_tready = 1'b1;  ovr_axis_tready = 1'b1; end
         FLUSH_MAIN  :  begin s_axis_tready = 1'b1;  ovr_axis_tready = 1'b0; end
         FLUSH_OVR   :  begin s_axis_tready = 1'b0;  ovr_axis_tready = 1'b1; end
         MIX_OUT     :  begin s_axis_tready = m_axis_tready;  ovr_axis_tready = m_axis_tready; end
         default     :  begin s_axis_tready = 1'b0;  ovr_axis_tready = 1'b0; end
      endcase
   end
   else begin
      case ( cs )
         DETECT_SOF  :  begin s_axis_tready = 1'b1;  ovr_axis_tready = 1'b0; end
         FLUSH_MAIN  :  begin s_axis_tready = 1'b1;  ovr_axis_tready = 1'b0; end
         FLUSH_OVR   :  begin s_axis_tready = 1'b0;  ovr_axis_tready = 1'b0; end
         MIX_OUT     :  begin s_axis_tready = m_axis_tready;  ovr_axis_tready = 1'b0; end
         default     :  begin s_axis_tready = 1'b0;  ovr_axis_tready = 1'b0; end
      endcase
   end
end


/***********************************************************************
// Blend & Data Out
***********************************************************************/
always @(posedge m_axis_aclk or negedge m_axis_aresetn) begin
   if (!m_axis_aresetn) begin
      tdata    <= 'd0;
   end
   else begin
      // Data Generation
      if (!m_axis_tready) begin
         tdata <= tdata;
      end
      else if (!cdc_mix_en) begin
         // Main Data Out
         tdata <= s_axis_tdata;
      end
      else if (ovr_axis_tdata == cdc_mix_colorkey) begin
         // Colorkey Apply
         tdata <= s_axis_tdata;
      end
      else begin
         // Overlay data
         tdata <= ovr_axis_tdata;
      end
   end
end
/**********************************************************************/
assign m_axis_tdata = tdata ;


/***********************************************************************
// Control Signal Out
***********************************************************************/
always @(posedge m_axis_aclk or negedge m_axis_aresetn) begin
   if (!m_axis_aresetn) begin
      tvalid      <= 1'b0;
      tlast       <= 1'b0;
      tuser       <= 1'b0;
   end
   else begin
      // Data Generation
      if (!m_axis_tready) begin
         tvalid   <= tvalid;
         tlast    <= tlast ;
         tuser    <= tuser ;
      end
      else if (cdc_mix_en) begin
         tvalid   <= s_axis_tvalid & ovr_axis_tvalid;
         tlast    <= s_axis_tlast  & ovr_axis_tlast;
         tuser    <= s_axis_tuser  & ovr_axis_tuser;
      end
      else begin
         tvalid   <= s_axis_tvalid;
         tlast    <= s_axis_tlast ;
         tuser    <= s_axis_tuser ;
      end
   end
end
/**********************************************************************/
assign m_axis_tvalid = tvalid;
assign m_axis_tlast  = tlast ;
assign m_axis_tuser  = tuser ;


endmodule