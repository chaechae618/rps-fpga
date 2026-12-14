
#ifndef __DEVICE_H__
#define __DEVICE_H__

/*
 * ZYNQ Device
 */
#include <stdint.h>

typedef struct _tVIDEO_DATA {
	unsigned int     data_len;
	int     width;
	int     height;
	//unsigned short *data;
    unsigned int *data;
	struct timeval tv;
} VIDEO_DATA;

typedef void (*PFNVIDEONOTIFY) (VIDEO_DATA *pdata);

typedef struct _tDeviceInit{
    PFNVIDEONOTIFY pfnVideoNotify;
}DEVICEINIT;

typedef struct _tZynqMmap{
	unsigned long fullHDSize;
	int fd_mem;
	void *pFmcRegisterBase;;
	void *pCAMERA0;
	void *pCAMERA1;
	uint8_t *pOVERLAY0;
	uint8_t *pOVERLAY1;
	void *pGPIOPMOD_A;
	void *pGPIOPMOD_B;
	void *pPAT_MODE;
	void *pFmcTouchControlBase;
    void *pFbWriteTpgBase;
    void *pFbWriteCamBase;
    void *pFbReadCamBase;
    void *pMixerBase;
    //void *pMixerOvrBase;
    void *pVpCscBase;
    void *pTpgBase;
	size_t page_size;
	size_t mem_alloc_size;
}ZYNQMMAP, *PZYNQMMAP;
PZYNQMMAP pZynqMmap;

typedef struct _tZynqDevice{
	int hdmiFd;
	int cameraFd;
	int fpsGop;
	int videoCaptureLoop;

	pthread_t videoCapture_thd;

	PFNVIDEONOTIFY pfnVideoNotify;

	PZYNQMMAP pZynqMmap;
} ZYNQDEVICE, *PZYNQDEVICE;
PZYNQDEVICE pZynqDevice;

int deviceInit(DEVICEINIT *devInit);

/*
 * ZYNQ mmap
 */

#define MEM_DEVICE_NAME "/dev/mem"


#define MEM_DEVICE_NAME "/dev/mem"

#define LCD_CENTER_COORD_BASE_ADDR			0x41200000
#define AXI_CAMERA_BASE_ADDR				0x41210000
#define AXI_OVERLAY_BASE_ADDR				0x41220000
#define GPIO_PMOD_A_BASE_ADDR				0x40010000

#define GPIO_PMOD_B_BASE_ADDR				0x41210000
#define PERI_SETUP_BASE_ADDR				0x41250000
#define PERI_STATUS_BASE_ADDR				0x41260000

#define I2C_CAM_BASE_ADDR					0x41600000

#define FB_WR_CAM_BASE_ADDR					0x83c00000
#define FB_WR_TPG_BASE_ADDR					0x83c10000
#define FB_RD_CAM_BASE_ADDR					0x83c20000
#define MIXER_BASE_ADDR					    0x83c30000
//#define MIXER_OVR_BASE_ADDR					MIXER_BASE_ADDR+LAYER1
#define VP_CSC_BASE_ADDR					0x83c40000
#define TPG_BASE_ADDR					    0x83c50000


#define DPU_EU_BASE_ADDR					0x4F000000


// New Version
#define FMC_REGISTER_BASE_ADDR      0x40000000
#define LOGIC_VER       			0x00
#define RW_TEST			            0x04
#define PERI_RESET			        0x08
#define LCD_CONTROL		            0x0C
#define CAM_DECODER_CONTROL         0x10
#define PATTERN_CONTROL             0x14
#define PATTERN_BACKGROUND_COLOR	0x18

// Camera Register
#define AXI_CAMERA0_ADDRESS		0x0
#define AXI_CAMERA1_ADDRESS		0x8

#define CAMERA0_BUFF_ADDR 0x9000000
#define CAMERA1_BUFF_ADDR 0xA000000

// Overlay Register
#define AXI_OVERLAY0_ADDRESS	0x0
#define AXI_OVERLAY1_ADDRESS	0x8

#define OVERLAY0_BUFF_ADDR 0xB000000
#define OVERLAY1_BUFF_ADDR 0x11200000

// Touch
#define FMC_TOUCH_CONTROL_BASE_ADDR			0x40020000
#define TOUCH_PAD_WRITE					0x00
#define TOUCH_PAD_READ					0x04
#define TOUCH_PAD_TRI					0x08
#define TOUCH_PAD_FORCE_INT_VALUE		0x0C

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

#define TPG_BASE_ADDR					    0x83c50000

enum{
	LCD_DRV_CTRL=0,
	LCD_W_LED_CTRL,
	LCD_W_LED_EN,
	LCD_DITH,
	LCD_UPDN,
	LCD_SHLR,
	LCD_MODE,
	LCD_rstb,
	TOUCH_rstb,
	CAM_en,
	PAT_en,
	LCD_en,
	HDMI_en,
	OVERLAY_en,
	SETTING_MAX,
};

int mem_open();
void *create_mmap(int size, int fd, int base_addr);
void *create_mmap_overlay(void* virtualAddress, int size, int fd, int base_addr);
void free_mmap(void *pMEM, int fd, int size);
void mem_close(int fd);
void reg_write(void *base, unsigned int offset, unsigned int value);
unsigned int reg_read(void *base, unsigned int offset);

/*
 * ZSK HDMI Control
 */
enum{
	HDMI_DISABLE=0,
	HDMI_ENABLE,
};
#define HDMI_PATTERN_COUNT 7
#define HDMI_S_ADDR (0x39)
#define HDMI_DEVICE_NAME "/dev/i2c-0"
int hdmiInit(int fd);
int hdmiI2COpen();
void hdmiEnableControl(int mode);
void hdmiPatternControl();

/*
 * i2c
 */
#define I2C_READ  1
#define I2C_WRITE 0
char I2CReadReg (int fd, unsigned char dev, unsigned char addr);
int I2CWriteReg (int fd, unsigned char dev, unsigned char addr, unsigned char reg );
int I2CRead(int fd, unsigned char dev, unsigned char addr[2], unsigned char reg[], int count );
int I2CWrite(int fd, unsigned char dev, unsigned char addr[2], unsigned char reg[], int count );

/*
 * ZSK PMOD
 */
#define PMOD_DATA (0x0)
#define PMOD_TRIS (0x4)
void setPmodADirection(unsigned int maskValue);
void setPmodBDirection(unsigned int maskValue);
unsigned int readPmodAData();
void writePmodAData(int pModData);
unsigned int readPmodATriData();
unsigned int readPmodBData();
void writePmodBData(int pModData);
unsigned int readPmodBTriData();

/*
 * Camera
 */
#define ZN220_DEVICE_NAME "/dev/i2c-1"
#define ZN220_DEVICE_ID  (0x80 >> 1)
enum {
	VIDEO_STREAM_CAM_RECORD = 1,
};

enum {
	VIDEO_RESOL_1920_X_1080 = 1,
	VIDEO_RESOL_1280_X_720,
	VIDEO_RESOL_640_X_360,
	VIDEO_RESOL_320_X_180,
	VIDEO_RESOL_MAX,
};

enum {
	VIDEO_FLAG_KEY_FRAME = 0x1,
};

/*
 *FrameBuffer
 */
#define FB_X_RES 800
#define FB_Y_RES 480

/*
 * Touch
 */
#define TOUCH_DEVICE_NAME "/dev/i2c-1"
#define TOUCH_DEVICE_ID  (0xBA >> 1)
int touch_open();
int touch_init(int fd);
void touch_close(int fd);

/*
 * LCD
 */

typedef struct _guiLbtRect{
	unsigned int sX;
	unsigned int sY;
	unsigned int objW;
	unsigned int objH;
}LBTN_RECT;

#define X_OFFSET 560
#define Y_OFFSET 300

#ifdef __cplusplus
extern "C" {
#endif
int lcdClear(int x, int y, int width, int height);
#ifdef __cplusplus
};
#endif

#ifdef __cplusplus
extern "C" {
#endif
//int lcdDraw(LBTN_RECT objRect, unsigned short color, int thickness);
int lcdDraw(LBTN_RECT objRect, unsigned int color, int thickness);
#ifdef __cplusplus
};
#endif

#ifdef __cplusplus
extern "C" {
#endif
int lcd();
#ifdef __cplusplus
};
#endif

#endif // __DEVICE_H__
