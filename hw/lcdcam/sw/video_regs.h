#include "xil_types.h"
#include "xil_io.h"

// Reset
#define FB_WRITE_CAM    0
#define FB_WRITE_PROC   1
#define FB_READ_CAM     2
#define VIDEO_MXIER     3
#define VP_CSC_CAM      4
#define PATTERN_GEN     5

// CSC Video Formats
#define RGB		0
#define YUV444	1
#define YUV422	2
#define YUV420	3

// Frame Buffer Pixel Formats
#define RGBX8   10
#define RGB8    20
#define BGR8    29

// GPIO  (PS GPIO base: SDT name, old name, or the fixed Zynq-7000 address)
#if !defined(XPAR_PS7_GPIO_0_BASEADDR)
#if defined(XPAR_XGPIOPS_0_BASEADDR)
#define XPAR_PS7_GPIO_0_BASEADDR XPAR_XGPIOPS_0_BASEADDR
#else
#define XPAR_PS7_GPIO_0_BASEADDR 0xE000A000U
#endif
#endif
#define DATA_2  0x48    // Output Data (GPIO Bank2, EMIO)
#define DIRM_2  0x284   // Direction mode (GPIO Bank2, EMIO)
#define OEN_2   0x288   // Output enable (GPIO Bank2, EMIO)

#define GPIO_DATA   (XPAR_PS7_GPIO_0_BASEADDR + DATA_2)
#define GPIO_DIRM   (XPAR_PS7_GPIO_0_BASEADDR + DIRM_2)
#define GPIO_OEN    (XPAR_PS7_GPIO_0_BASEADDR + OEN_2)


// Base Address
#define FB_WR_CAM_BASE_ADDR     0x83c00000
#define FB_WR_TPG_BASE_ADDR	    0x83c10000
#define FB_RD_CAM_BASE_ADDR		0x83c20000
#define MIXER_BASE_ADDR			0x83c30000
#define VP_CSC_BASE_ADDR    	0x83c40000
#define TPG_BASE_ADDR		    0x83c50000

#define CAM_IMG_BUFF_ADDR       0x10000000
#define CAM_IMG_BUFF            CAM_IMG_BUFF_ADDR

// Frame Buffer
#define FB_CONTROL                      0x00
#define FB_G_INT_EN                     0x04
#define FB_IP_INT_EN                    0x08
#define FB_IP_INT_SR                    0x0C
#define FB_WIDTH                        0x10
#define FB_HEIGH                        0x18
#define FB_STRIDE                       0x20
#define FB_VIDEO_FORMAT                 0x28
#define FB_BUFFER1                      0x30
#define FB_BUFFER2                      0x3C

// MIXER
#define MIXER_CONTROL                   0x00
#define MIXER_G_INT_EN                  0x04
#define MIXER_IP_INT_EN                 0x08
#define MIXER_IP_INT_SR                 0x0C
#define MIXER_WIDTH                     0x10
#define MIXER_HEIGH                     0x18
#define MIXER_LAYER_EN                  0x40

#define LAYER1                          0x0200
#define LAYER_ALPHA                     0x000
#define LAYER_START_X                   0x008
#define LAYER_START_Y                   0x010
#define LAYER_WIDTH                     0x018
#define LAYER_STRIDE                    0x020
#define LAYER_HEIGHT                    0x028
#define LAYER_SCALE                     0x030
#define LAYER_BUFFER1                   0x040
#define LAYER_BUFFER2                   0x04C


// VP_CSC
#define CSC_CONTROL                     0x00
#define CSC_G_INT_EN                    0x04
#define CSC_IP_INT_EN                   0x08
#define CSC_IP_INT_SR                   0x0C
#define CSC_IN_VIDEO_FORMAT             0x10
#define CSC_OUT_VIDEO_FORMAT            0x18
#define CSC_WIDTH                       0x20
#define CSC_HEIGH                       0x28
#define CSC_COLUMN_START                0x30
#define CSC_COLUMN_END                  0x38
#define CSC_ROW_START                   0x40
#define CSC_ROW_END                     0x48
#define CSC_COEFF_K11                   0x50
#define CSC_COEFF_K12                   0x58
#define CSC_COEFF_K13                   0x60
#define CSC_COEFF_K21                   0x68
#define CSC_COEFF_K22                   0x70
#define CSC_COEFF_K23                   0x78
#define CSC_COEFF_K31                   0x80
#define CSC_COEFF_K32                   0x88
#define CSC_COEFF_K33                   0x90
#define CSC_COEFF_R                     0x98
#define CSC_COEFF_G                     0xa0
#define CSC_COEFF_B                     0xa8
#define CSC_CLAMP_MIN                   0xB0
#define CSC_CLAMP_MAX                   0xB8

// Frame Buffer Write CAM
#define FB_WR_CAM_CONTROL               (FB_WR_CAM_BASE_ADDR + FB_CONTROL)
#define FB_WR_CAM_G_INT_EN              (FB_WR_CAM_BASE_ADDR + FB_G_INT_EN)
#define FB_WR_CAM_IP_INT_EN             (FB_WR_CAM_BASE_ADDR + FB_IP_INT_EN)
#define FB_WR_CAM_IP_INT_SR             (FB_WR_CAM_BASE_ADDR + FB_IP_INT_SR)
#define FB_WR_CAM_WIDTH                 (FB_WR_CAM_BASE_ADDR + FB_WIDTH)
#define FB_WR_CAM_HEIGH                 (FB_WR_CAM_BASE_ADDR + FB_HEIGH)
#define FB_WR_CAM_STRIDE                (FB_WR_CAM_BASE_ADDR + FB_STRIDE)
#define FB_WR_CAM_VIDEO_FORMAT          (FB_WR_CAM_BASE_ADDR + FB_VIDEO_FORMAT)
#define FB_WR_CAM_BUFFER1               (FB_WR_CAM_BASE_ADDR + FB_BUFFER1)
#define FB_WR_CAM_BUFFER2               (FB_WR_CAM_BASE_ADDR + FB_BUFFER2)

// Frame Buffer Write CAM
#define FB_RD_CAM_CONTROL               (FB_RD_CAM_BASE_ADDR + FB_CONTROL)
#define FB_RD_CAM_G_INT_EN              (FB_RD_CAM_BASE_ADDR + FB_G_INT_EN)
#define FB_RD_CAM_IP_INT_EN             (FB_RD_CAM_BASE_ADDR + FB_IP_INT_EN)
#define FB_RD_CAM_IP_INT_SR             (FB_RD_CAM_BASE_ADDR + FB_IP_INT_SR)
#define FB_RD_CAM_WIDTH                 (FB_RD_CAM_BASE_ADDR + FB_WIDTH)
#define FB_RD_CAM_HEIGH                 (FB_RD_CAM_BASE_ADDR + FB_HEIGH)
#define FB_RD_CAM_STRIDE                (FB_RD_CAM_BASE_ADDR + FB_STRIDE)
#define FB_RD_CAM_VIDEO_FORMAT          (FB_RD_CAM_BASE_ADDR + FB_VIDEO_FORMAT)
#define FB_RD_CAM_BUFFER1               (FB_RD_CAM_BASE_ADDR + FB_BUFFER1)
#define FB_RD_CAM_BUFFER2               (FB_RD_CAM_BASE_ADDR + FB_BUFFER2)

// Frame Buffer Write CAM
#define VIDEO_MIXER_CONTROL             (MIXER_BASE_ADDR + MIXER_CONTROL)
#define VIDEO_MIXER_G_INT_EN            (MIXER_BASE_ADDR + MIXER_G_INT_EN)
#define VIDEO_MIXER_IP_INT_EN           (MIXER_BASE_ADDR + MIXER_IP_INT_EN)
#define VIDEO_MIXER_IP_INT_SR           (MIXER_BASE_ADDR + MIXER_IP_INT_SR)
#define VIDEO_MIXER_WIDTH               (MIXER_BASE_ADDR + MIXER_WIDTH)
#define VIDEO_MIXER_HEIGH               (MIXER_BASE_ADDR + MIXER_HEIGH)
#define VIDEO_MIXER_LAYER_EN            (MIXER_BASE_ADDR + MIXER_LAYER_EN)
#define VIDEO_MIXER_LAYER1              (MIXER_BASE_ADDR + LAYER1)

// VP_CSC
#define VP_CSC_CONTROL                     (VP_CSC_BASE_ADDR + CSC_CONTROL         )
#define VP_CSC_G_INT_EN                    (VP_CSC_BASE_ADDR + CSC_G_INT_EN        )
#define VP_CSC_IP_INT_EN                   (VP_CSC_BASE_ADDR + CSC_IP_INT_EN       )
#define VP_CSC_IP_INT_SR                   (VP_CSC_BASE_ADDR + CSC_IP_INT_SR       )
#define VP_CSC_IN_VIDEO_FORMAT             (VP_CSC_BASE_ADDR + CSC_IN_VIDEO_FORMAT )
#define VP_CSC_OUT_VIDEO_FORMAT            (VP_CSC_BASE_ADDR + CSC_OUT_VIDEO_FORMAT)
#define VP_CSC_WIDTH                       (VP_CSC_BASE_ADDR + CSC_WIDTH           )
#define VP_CSC_HEIGH                       (VP_CSC_BASE_ADDR + CSC_HEIGH           )
#define VP_CSC_COLUMN_START                (VP_CSC_BASE_ADDR + CSC_COLUMN_START    )
#define VP_CSC_COLUMN_END                  (VP_CSC_BASE_ADDR + CSC_COLUMN_END      )
#define VP_CSC_ROW_START                   (VP_CSC_BASE_ADDR + CSC_ROW_START       )
#define VP_CSC_ROW_END                     (VP_CSC_BASE_ADDR + CSC_ROW_END         )
#define VP_CSC_COEFF_K11                   (VP_CSC_BASE_ADDR + CSC_COEFF_K11       )
#define VP_CSC_COEFF_K12                   (VP_CSC_BASE_ADDR + CSC_COEFF_K12       )
#define VP_CSC_COEFF_K13                   (VP_CSC_BASE_ADDR + CSC_COEFF_K13       )
#define VP_CSC_COEFF_K21                   (VP_CSC_BASE_ADDR + CSC_COEFF_K21       )
#define VP_CSC_COEFF_K22                   (VP_CSC_BASE_ADDR + CSC_COEFF_K22       )
#define VP_CSC_COEFF_K23                   (VP_CSC_BASE_ADDR + CSC_COEFF_K23       )
#define VP_CSC_COEFF_K31                   (VP_CSC_BASE_ADDR + CSC_COEFF_K31       )
#define VP_CSC_COEFF_K32                   (VP_CSC_BASE_ADDR + CSC_COEFF_K32       )
#define VP_CSC_COEFF_K33                   (VP_CSC_BASE_ADDR + CSC_COEFF_K33       )
#define VP_CSC_COEFF_R                     (VP_CSC_BASE_ADDR + CSC_COEFF_R         )
#define VP_CSC_COEFF_G                     (VP_CSC_BASE_ADDR + CSC_COEFF_G         )
#define VP_CSC_COEFF_B                     (VP_CSC_BASE_ADDR + CSC_COEFF_B         )
#define VP_CSC_CLAMP_MIN                   (VP_CSC_BASE_ADDR + CSC_CLAMP_MIN       )
#define VP_CSC_CLAMP_MAX                   (VP_CSC_BASE_ADDR + CSC_CLAMP_MAX       )



void LogicReset(u8 modlue);
void setFbWriteCam(int width, int heigh, int format, u32 bufferAddr);
void setFbReadCam(int width, int heigh, int format, u32 bufferAddr);
void setVpCsc(int width, int heigh, int inFormat, int outFormat);
void setVideoMixer(int width, int heigh);