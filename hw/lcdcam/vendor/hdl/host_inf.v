/*-----------------------------------------------------------------------------
--                                                                      //
--   Copyright (c) Libertron Co., LTD. 2023                             //
--   ALL RIGHTS RESERVED                                                //
--                                                                      //
--   THIS PROGRAM IS THE PROPERTY OF Libertron Co., LTD. AND IS         //
--   BEING PROVIDED TO YOU PURSUANT TO A LICENSE AGREEMENT THAT         //
--   SETS FORTH CERTAIN TERMS AND CONDITIONS FOR USE OF THIS PROGRAM.   //
--   YOU MAY NOT COPY, DISTRIBUTE, USE OR OTHERWISE CREATE DERIVATIVES  //
--   OF THIS SOFTWARE EXCEPT AS PROVIDED IN THE LICENSE AGREEMENT.      //
--                                                                      //
--////////////////////////////////////////////////////////////////////////
-- IP Name       : Host Interface                                       //
-- IP Revision   : 1                                                    //
-- File Name     : host_inf.v                                           //
-- File Revision : 1.0                                                  //
-- Date          : 2023/01/25                                           //
-- Authors       : Libertron R&D Center                                 //
-- IP Revision History													//
--                                                                      //
--////////////////////////////////////////////////////////////////////////
---------------------------------------------------------------------------*/
`timescale 1ns/ 100ps

module host_inf  
#(
  parameter HOST_BASE_ADDR = 32'h60000000
)
(
/*****************************************************
** Input Signal Define                              **
*****************************************************/
input wire          clk             ,
input wire          rstb            ,
input wire          cpu_csb_in      ,
input wire          cpu_wrb_in      ,
input wire          cpu_rdb_in      ,
input wire  [31:0]  cpu_addr_in     ,
input wire  [31:0]  cpu_din         ,
/*****************************************************
** Output Signal Define                            **
*****************************************************/
output wire [31:0]  cpu_dout        ,
output reg          CAM_rstb        ,
output reg          LCD_rstb        ,
output reg          Touch_rstb      ,
output reg          LCD_mode        ,
output reg          LCD_shlr        ,
output reg          LCD_updn        ,
output reg          LCD_dith        ,
output reg          LCD_W_LED_en    ,
output reg          LCD_W_LED_ctrl  ,
output reg          LCD_DRV_ctrl    ,
output reg          decoder_en      ,
output reg  [0:0]   dec_bit_mode    ,
output reg          ptg_paten       ,
output reg  [03:0]  ptg_patsel      ,
output reg  [23:0]  ptg_bgcolor     ,
output reg  [11:0]  win_pos_x       ,
output reg  [11:0]  win_pos_y       ,
output reg  [11:0]  win_len_x       ,
output reg  [11:0]  win_len_y
);


/*************************************************************
** Parameter Define Area                                    **
*************************************************************/
// Register Address
localparam VERSION_REG     = HOST_BASE_ADDR + 32'h0000_0000;
localparam TEST_REG        = HOST_BASE_ADDR + 32'h0000_0004;
localparam PERI_RST_REG    = HOST_BASE_ADDR + 32'h0000_0008;
localparam LCD_CTRL_REG    = HOST_BASE_ADDR + 32'h0000_000C;
localparam DEC_CTRL_REG    = HOST_BASE_ADDR + 32'h0000_0010;
localparam PAT_CTRL_REG    = HOST_BASE_ADDR + 32'h0000_0014;
localparam PAT_BG_REG      = HOST_BASE_ADDR + 32'h0000_0018;
localparam CROP_X_POS_REG  = HOST_BASE_ADDR + 32'h0000_001C;
localparam CROP_Y_POS_REG  = HOST_BASE_ADDR + 32'h0000_0020;
localparam CROP_X_LEN_REG  = HOST_BASE_ADDR + 32'h0000_0024;
localparam CROP_Y_LEN_REG  = HOST_BASE_ADDR + 32'h0000_0028;


/*************************************************************
** Register Define Area                                     **
*************************************************************/
reg         uc_wrt_1	         ;
reg         uc_wrt_2	         ;
reg         uc_wrt_3	         ;
reg         syn_cpu_wr        ;
reg         syn_cpu_rd        ;
reg         uc_rdt_1          ;
reg  [31:0] cpu_addr_buf      ;
reg  [31:0] cpu_din_buf       ;
reg  [31:0] test_reg_value    ;


/*************************************************************
** Wire Define Area                                         **
*************************************************************/


/*************************************************************
** Host Address Latch                                       **
*************************************************************/
always @(posedge clk or negedge rstb) begin
   if (!rstb) begin
      cpu_addr_buf      <= 0;
   end
   else begin
   	  if ( !cpu_csb_in ) begin
   	     cpu_addr_buf <= cpu_addr_in;
   	  end
   end
end


/*************************************************************
** Host Write Data Latch                                    **
*************************************************************/
always @(posedge clk or negedge rstb) begin
   if (!rstb) begin
      cpu_din_buf       <= 0;
   end
   else begin
   	  if (!(cpu_csb_in | cpu_wrb_in)) begin
   	     cpu_din_buf <= cpu_din;
   	  end
   end
end


/*************************************************************
** Write Signal Sync.                                       **
*************************************************************/
always @(posedge clk or negedge rstb) begin
   if (!rstb) begin
      uc_wrt_1	   <= 1;
      uc_wrt_2	   <= 1;
      uc_wrt_3	   <= 1;
      uc_rdt_1	   <= 1;
      syn_cpu_wr  <= 0;
      syn_cpu_rd  <= 0;
   end
   else begin
   	uc_wrt_1	   <= (cpu_csb_in | cpu_wrb_in);
      uc_wrt_2	   <= uc_wrt_1;
      uc_wrt_3	   <= uc_wrt_2;
      syn_cpu_wr  <= (~uc_wrt_2 & uc_wrt_3);
      /****************************************/
      uc_rdt_1	   <= (cpu_csb_in | cpu_rdb_in);
      syn_cpu_rd	<= (~(cpu_csb_in | cpu_rdb_in) & uc_rdt_1);
   end
end


/*************************************************************
** Register Write                                          **
*************************************************************/
always @(posedge clk or negedge rstb) begin
    if (!rstb) begin
       test_reg_value       <= 'd0;
       CAM_rstb             <= 1'b0;
       LCD_rstb             <= 1'b0;
       Touch_rstb           <= 1'b0;
       LCD_mode             <= 1'b1;
       LCD_shlr             <= 1'b1;
       LCD_updn             <= 1'b0;
       LCD_dith             <= 1'b0;
       LCD_W_LED_en         <= 1'b0;
       LCD_W_LED_ctrl       <= 1'b1;
       LCD_DRV_ctrl         <= 1'b1;
       decoder_en           <= 1'b1;
       dec_bit_mode         <= 1'b0;
       ptg_paten            <= 1'b0;
       ptg_patsel           <= 4'd6;
       ptg_bgcolor          <= {8'd0, 8'd0, 8'd0};
       win_pos_x            <= 'd0;
       win_pos_y            <= 'd0;
       win_len_x            <= 'd800;
       win_len_y            <= 'd480;
    end
    else begin
       if ((cpu_addr_buf == TEST_REG) && syn_cpu_wr) begin
           test_reg_value   <= cpu_din_buf[31:0];
       end
       if ((cpu_addr_buf == PERI_RST_REG) && syn_cpu_wr) begin
           CAM_rstb         <= cpu_din_buf[0];
           LCD_rstb         <= cpu_din_buf[1];
           Touch_rstb       <= cpu_din_buf[2];
       end
       if ((cpu_addr_buf == LCD_CTRL_REG) && syn_cpu_wr) begin
           LCD_mode         <= cpu_din_buf[6];
           LCD_shlr         <= cpu_din_buf[5];
           LCD_updn         <= cpu_din_buf[4];
           LCD_dith         <= cpu_din_buf[3];
           LCD_W_LED_en     <= cpu_din_buf[2];
           LCD_W_LED_ctrl   <= cpu_din_buf[1];
           LCD_DRV_ctrl     <= cpu_din_buf[0];
       end
       if ((cpu_addr_buf == DEC_CTRL_REG) && syn_cpu_wr) begin
           decoder_en       <= cpu_din_buf[0];
           dec_bit_mode     <= cpu_din_buf[1];
       end
       if ((cpu_addr_buf == PAT_CTRL_REG) && syn_cpu_wr) begin
           ptg_paten        <= cpu_din_buf[0];
           ptg_patsel       <= cpu_din_buf[4:1];
       end
       if ((cpu_addr_buf == PAT_BG_REG) && syn_cpu_wr) begin
           ptg_bgcolor      <= cpu_din_buf[23:0];
       end
       if ((cpu_addr_buf == CROP_X_POS_REG) && syn_cpu_wr) begin
           win_pos_x        <= cpu_din_buf[11:0];
       end
       if ((cpu_addr_buf == CROP_Y_POS_REG) && syn_cpu_wr) begin
           win_pos_y        <= cpu_din_buf[11:0];
       end
       if ((cpu_addr_buf == CROP_X_LEN_REG) && syn_cpu_wr) begin
           win_len_x        <= cpu_din_buf[11:0];
       end
       if ((cpu_addr_buf == CROP_Y_LEN_REG) && syn_cpu_wr) begin
           win_len_y        <= cpu_din_buf[11:0];
       end
    end
end


           
/*************************************************************
-- Register Read
*************************************************************/ 
assign cpu_dout =   (cpu_addr_buf == VERSION_REG    ) ? {32'h2023_0308                  } :
                    (cpu_addr_buf == TEST_REG       ) ? {test_reg_value                 } :
                    (cpu_addr_buf == PERI_RST_REG   ) ? {Touch_rstb, LCD_rstb, CAM_rstb } :
                    (cpu_addr_buf == LCD_CTRL_REG   ) ? {LCD_mode, LCD_shlr, LCD_updn, LCD_dith, LCD_W_LED_en, LCD_W_LED_ctrl, LCD_DRV_ctrl} :
                    (cpu_addr_buf == DEC_CTRL_REG   ) ? {dec_bit_mode, decoder_en       } :
                    (cpu_addr_buf == PAT_CTRL_REG   ) ? {ptg_patsel, ptg_paten          } :
                    (cpu_addr_buf == PAT_BG_REG     ) ? {ptg_bgcolor                    } :
                    (cpu_addr_buf == CROP_X_POS_REG ) ? {win_pos_x                      } :
                    (cpu_addr_buf == CROP_Y_POS_REG ) ? {win_pos_y                      } :
                    (cpu_addr_buf == CROP_X_LEN_REG ) ? {win_len_x                      } :
                    (cpu_addr_buf == CROP_Y_LEN_REG ) ? {win_len_y                      } :
                                                        32'd0;


endmodule