
#include "xiicps.h"

#define FMC_REGISTER_BASE_ADDR      0x40000000
#define LOGIC_VER       			(FMC_REGISTER_BASE_ADDR + 0x00)
#define RW_TEST			            (FMC_REGISTER_BASE_ADDR + 0x04)
#define FMC_PERI_RESET			        (FMC_REGISTER_BASE_ADDR + 0x08)
#define FMC_LCD_CONTROL		            (FMC_REGISTER_BASE_ADDR + 0x0C)
#define CAM_DECODER_CONTROL         (FMC_REGISTER_BASE_ADDR + 0x10)
#define PATTERN_CONTROL             (FMC_REGISTER_BASE_ADDR + 0x14)
#define PATTERN_BACKGROUND_COLOR	(FMC_REGISTER_BASE_ADDR + 0x18)

// IIC
/* Camera I2C = PS I2C1 (EMIO). Vitis 2025.x (SDT) looks drivers up by base address. */
#if defined(XPAR_XIICPS_1_BASEADDR)
#define IIC_BASEADDR XPAR_XIICPS_1_BASEADDR
#else
#define IIC_BASEADDR 0xE0005000U
#endif
#if defined(XPAR_XIICPS_1_DEVICE_ID)
#define IIC_DEVICE_ID XPAR_XIICPS_1_DEVICE_ID
#endif
#define IIC_SCLK_RATE 100000

void fmcLcdReset(void);
int fmcLCD_Init(void);

int iicInit(void);
int I2CReadReg (u8 deviceID, u8 regAddr);
int I2CWriteReg(u8 deviceID, u8 regAddr, u8 data);
