
#include <stdio.h>
#include "sleep.h"
#include "xil_printf.h"
#include "xparameters.h"
#include "main.h"
#include "fmc.h"
#include "tp2825B.h"

int main(void)
{
    printf("FMC LCD settings\n");
    fmcLcdReset();
    fmcLCD_Init();

    printf("FB_WRITE_CAM settings\n");
    setFbWriteCam(800, 480, RGB8, CAM_IMG_BUFF);

    printf("VP_CSC_CAM settings\n");
    setVpCsc(800, 480, YUV422, RGB);
    
    printf("FB_READ_CAM settings\n");
    setFbReadCam(800, 480, RGB8, CAM_IMG_BUFF);

    printf("VIDEO_MXIER settings\n");
    setVideoMixer(800, 480);

    printf("IIC settings\n");
    iicInit();
    
    printf("Camera settings\n");
    tp2825b_init();

    return XST_SUCCESS;
}

/*******************************************************************************
* @ Function Name  : LogicReset
* @ Description    : LogicReset
* @ Return         : None
*******************************************************************************/
void LogicReset(u8 modlue)
{
    u32 tmp;
    tmp = Xil_In32(GPIO_DIRM);
    tmp |= 1<< modlue;
    Xil_Out32(GPIO_DIRM, tmp);		// Direction

    tmp = Xil_In32(GPIO_OEN);
    tmp |= 1<< modlue;
    Xil_Out32(GPIO_OEN, tmp);		// Output Enable

    tmp = Xil_In32(GPIO_DATA);
    tmp &= ~(1<<modlue);
    Xil_Out32(GPIO_DATA,  tmp);
    usleep(1000);
    tmp |= 1<< modlue;
    Xil_Out32(GPIO_DATA,  tmp);
}

/*******************************************************************************
* @ Function Name  : setFbWriteCam
* @ Description    : Camera Frame Buffer Setting
*                   For more information see (https://docs.xilinx.com/r/en-US/pg278-v-frmbuf/Register-Space)
* @ Return         : None
*******************************************************************************/
void setFbWriteCam(int width, int heigh, int format, u32 bufferAddr)
{
    LogicReset(FB_WRITE_CAM);
    
    // Control register
    //  Bit 0: ap_start (R/W/COH) (1)
    //  Bit 1: ap_done (R/COR)
    //  Bit 2: ap_idle (R)
    //  Bit 3: ap_ready (R)
    //  Bit 5: Flush pending AXI transactions (R/W)
    //  Bit 6: Flush done (R)
    //  Bit 7: auto_restart (R/W)

    Xil_Out32(FB_WR_CAM_CONTROL, 0x00);
    Xil_Out32(FB_WR_CAM_WIDTH, width);
    Xil_Out32(FB_WR_CAM_HEIGH, heigh);
    Xil_Out32(FB_WR_CAM_STRIDE, width*3);
    Xil_Out32(FB_WR_CAM_VIDEO_FORMAT, format);
    Xil_Out32(FB_WR_CAM_BUFFER1, bufferAddr);
    Xil_Out32(FB_WR_CAM_CONTROL, 0x81);
}

/*******************************************************************************
* @ Function Name  : setFbReadCam
* @ Description    : Camera Frame Buffer Setting
*                   For more information see (https://docs.xilinx.com/r/en-US/pg278-v-frmbuf/Register-Space)
* @ Return         : None
*******************************************************************************/
void setFbReadCam(int width, int heigh, int format, u32 bufferAddr)
{
    LogicReset(FB_READ_CAM);
    
    // Control register
    //  Bit 0: ap_start (R/W/COH) (1)
    //  Bit 1: ap_done (R/COR)
    //  Bit 2: ap_idle (R)
    //  Bit 3: ap_ready (R)
    //  Bit 5: Flush pending AXI transactions (R/W)
    //  Bit 6: Flush done (R)
    //  Bit 7: auto_restart (R/W)

    Xil_Out32(FB_RD_CAM_CONTROL, 0x00);
    Xil_Out32(FB_RD_CAM_WIDTH, width);
    Xil_Out32(FB_RD_CAM_HEIGH, heigh);
    Xil_Out32(FB_RD_CAM_STRIDE, width*3);
    Xil_Out32(FB_RD_CAM_VIDEO_FORMAT, format);
    Xil_Out32(FB_RD_CAM_BUFFER1, bufferAddr);
    Xil_Out32(FB_RD_CAM_CONTROL, 0x81);
}

/*******************************************************************************
* @ Function Name  : setVpCsc
* @ Description    : VpCsc Setting
*                   For more information see (https://docs.xilinx.com/r/en-US/pg231-v-proc-ss/Video-Processing-Subsystem-v2.4-Product-Guide)
* @ Return         : None
*******************************************************************************/
void setVpCsc(int width, int heigh, int inFormat, int outFormat)
{
    LogicReset(VP_CSC_CAM);
    Xil_Out32(VP_CSC_CONTROL, 0x00);
    Xil_Out32(VP_CSC_IN_VIDEO_FORMAT, inFormat);
    Xil_Out32(VP_CSC_OUT_VIDEO_FORMAT, outFormat);
    Xil_Out32(VP_CSC_WIDTH, width);
    Xil_Out32(VP_CSC_HEIGH, heigh);
    Xil_Out32(VP_CSC_COLUMN_START, 0x00);
    Xil_Out32(VP_CSC_COLUMN_END, width);
    Xil_Out32(VP_CSC_ROW_START, 0x00);
    Xil_Out32(VP_CSC_ROW_END, heigh);

    Xil_Out32(VP_CSC_COEFF_K11, 0x000012A1);
    Xil_Out32(VP_CSC_COEFF_K12, 0x00);
    Xil_Out32(VP_CSC_COEFF_K13, 0x00001CAE);
    Xil_Out32(VP_CSC_COEFF_K21, 0x000012A1);
    Xil_Out32(VP_CSC_COEFF_K22, 0x0000FC97);
    Xil_Out32(VP_CSC_COEFF_K23, 0x0000F77A);
    Xil_Out32(VP_CSC_COEFF_K31, 0x000012A1);
    Xil_Out32(VP_CSC_COEFF_K32, 0x000021CC);
    Xil_Out32(VP_CSC_COEFF_K33, 0x0);
    Xil_Out32(VP_CSC_COEFF_R, 0x00000308);
    Xil_Out32(VP_CSC_COEFF_G, 0x0000004D);
    Xil_Out32(VP_CSC_COEFF_B, 0x000002DF);
    Xil_Out32(VP_CSC_CLAMP_MIN, 0x00);
    Xil_Out32(VP_CSC_CLAMP_MAX, 0xFF);

    Xil_Out32(VP_CSC_CONTROL, 0x81);
}

/*******************************************************************************
* @ Function Name  : setVideoMixer
* @ Description    : Video Mixer Setting
*                   For more information see (https://docs.xilinx.com/r/en-US/pg243-v-mix/Video-Mixer-v5.2-LogiCORE-IP-Product-Guide)
* @ Return         : None
*******************************************************************************/
void setVideoMixer(int width, int heigh)
{
    LogicReset(VIDEO_MXIER);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_ALPHA   , 0x00);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_START_X   , 0x0);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_START_Y   , 0x0);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_WIDTH   , width);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_STRIDE   , width*3);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_HEIGHT   , heigh);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_SCALE   , 0x0);

    Xil_Out32(VIDEO_MIXER_CONTROL, 0x00);
    Xil_Out32(VIDEO_MIXER_WIDTH, width);
    Xil_Out32(VIDEO_MIXER_HEIGH, heigh);
    Xil_Out32(VIDEO_MIXER_LAYER_EN, 0x01);
    Xil_Out32(VIDEO_MIXER_CONTROL, 0x81);
}
