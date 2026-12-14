/*
 * Video pipeline setup - taken from the Libertron "7. LCD Camera Tutorial" main.c
 * (frame buffer write/read, color space converter, video mixer).
 * Change: setVideoMixer() also enables mixer layer 1, a memory (RGBA8) layer that the
 * game draws its overlay into (OVL_BUFF), on top of the camera image (master layer).
 *
 * Register offsets were checked against the Vitis 2025.2 drivers for the upgraded IPs
 * (v_frmbuf_wr/rd 3.0, v_mix 6.0): identical to the vendor's 2.4 / 5.2 values.
 */
#include <stdio.h>
#include "sleep.h"
#include "xil_printf.h"
#include "xparameters.h"
#include "video_regs.h"
#include "video.h"

void LogicReset(u8 modlue)
{
    u32 tmp;
    tmp = Xil_In32(GPIO_DIRM);
    tmp |= 1 << modlue;
    Xil_Out32(GPIO_DIRM, tmp);          // Direction

    tmp = Xil_In32(GPIO_OEN);
    tmp |= 1 << modlue;
    Xil_Out32(GPIO_OEN, tmp);           // Output Enable

    tmp = Xil_In32(GPIO_DATA);
    tmp &= ~(1 << modlue);
    Xil_Out32(GPIO_DATA, tmp);
    usleep(1000);
    tmp |= 1 << modlue;
    Xil_Out32(GPIO_DATA, tmp);
}

void setFbWriteCam(int width, int heigh, int format, u32 bufferAddr)
{
    LogicReset(FB_WRITE_CAM);
    Xil_Out32(FB_WR_CAM_CONTROL, 0x00);
    Xil_Out32(FB_WR_CAM_WIDTH, width);
    Xil_Out32(FB_WR_CAM_HEIGH, heigh);
    Xil_Out32(FB_WR_CAM_STRIDE, width * 3);
    Xil_Out32(FB_WR_CAM_VIDEO_FORMAT, format);
    Xil_Out32(FB_WR_CAM_BUFFER1, bufferAddr);
    Xil_Out32(FB_WR_CAM_CONTROL, 0x81);          // ap_start + auto_restart
}

void setFbReadCam(int width, int heigh, int format, u32 bufferAddr)
{
    LogicReset(FB_READ_CAM);
    Xil_Out32(FB_RD_CAM_CONTROL, 0x00);
    Xil_Out32(FB_RD_CAM_WIDTH, width);
    Xil_Out32(FB_RD_CAM_HEIGH, heigh);
    Xil_Out32(FB_RD_CAM_STRIDE, width * 3);
    Xil_Out32(FB_RD_CAM_VIDEO_FORMAT, format);
    Xil_Out32(FB_RD_CAM_BUFFER1, bufferAddr);
    Xil_Out32(FB_RD_CAM_CONTROL, 0x81);
}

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

/* Master layer = camera stream; layer 1 = RGBA8 overlay read from DDR (per-pixel alpha). */
void setVideoMixer(int width, int heigh)
{
    LogicReset(VIDEO_MXIER);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_ALPHA,   OVL_LAYER_ALPHA);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_START_X, 0x0);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_START_Y, 0x0);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_WIDTH,   width);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_STRIDE,  width * 4);       /* RGBA8: 4 bytes/pixel */
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_HEIGHT,  heigh);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_SCALE,   0x0);
    Xil_Out32(VIDEO_MIXER_LAYER1 + LAYER_BUFFER1, OVL_BUFF);

    Xil_Out32(VIDEO_MIXER_CONTROL, 0x00);
    Xil_Out32(VIDEO_MIXER_WIDTH, width);
    Xil_Out32(VIDEO_MIXER_HEIGH, heigh);
    Xil_Out32(VIDEO_MIXER_LAYER_EN, 0x03);                          /* master + layer 1 */
    Xil_Out32(VIDEO_MIXER_CONTROL, 0x81);
}

/* Same order as the vendor tutorial main(). Returns 0 on success. */
int videoInit(void)
{
    printf("FMC LCD settings\r\n");
    fmcLcdReset();
    fmcLCD_Init();

    printf("FB_WRITE_CAM settings\r\n");
    setFbWriteCam(FB_W, FB_H, RGB8, CAM_IMG_BUFF);

    printf("VP_CSC_CAM settings\r\n");
    setVpCsc(FB_W, FB_H, YUV422, RGB);

    printf("FB_READ_CAM settings\r\n");
    setFbReadCam(FB_W, FB_H, RGB8, CAM_IMG_BUFF);

    printf("VIDEO_MIXER settings (overlay at 0x%08x)\r\n", (unsigned)OVL_BUFF);
    setVideoMixer(FB_W, FB_H);

    printf("IIC settings\r\n");
    if (iicInit() != XST_SUCCESS) {
        printf("IIC init failed\r\n");
        return -1;
    }
    printf("Camera settings\r\n");
    tp2825b_init();
    return 0;
}
