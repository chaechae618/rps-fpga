
#include <stdio.h>
#include "sleep.h"
#include "xil_printf.h"
#include "xparameters.h"

#include "video_regs.h"
#include "fmc.h"


XIicPs Iic; /* Instance of the IIC Device */

/*******************************************************************************
* @ Function Name  : iicInit
* @ Description    : i2c Initialize
* @ Return         : XST_SUCCESS or XST_FAILURE
*******************************************************************************/
int iicInit(void)
{
    int Status;
    XIicPs_Config *Config;

#ifdef SDT
    Config = XIicPs_LookupConfig(IIC_BASEADDR);
#else
    Config = XIicPs_LookupConfig(IIC_DEVICE_ID);
#endif
    if (NULL == Config) {
        return XST_FAILURE;
    }

    Status = XIicPs_CfgInitialize(&Iic, Config, Config->BaseAddress);
    if (Status != XST_SUCCESS) {
        return XST_FAILURE;
    }

    /*
     * Set the IIC serial clock rate.
     */
    XIicPs_SetSClk(&Iic, IIC_SCLK_RATE); // 100KHz
    
    return XST_SUCCESS;
}

/*******************************************************************************
* @ Function Name  : I2CWriteReg
* @ Description    : Write 1 byte using I2C
* @ Return         : XST_SUCCESS or XST_FAILURE
*******************************************************************************/
int I2CWriteReg(u8 deviceID, u8 regAddr, u8 data)
{
    int Status;
    u8 buffer[2];

    buffer[0] = regAddr;
    buffer[1] = data;

    Status = XIicPs_MasterSendPolled(&Iic, buffer, sizeof(buffer), deviceID);
    if (Status != XST_SUCCESS) {
        printf("Failed to send I2C message.\n");
        return XST_FAILURE;
    }
    
    return XST_SUCCESS;
}
/*******************************************************************************
* @ Function Name  : I2CReadReg
* @ Description    : Read 1 byte using I2C
* @ Return         : XST_SUCCESS or XST_FAILURE
*******************************************************************************/
int I2CReadReg (u8 deviceID, u8 regAddr)
{
    int Status;
    u8 buffer;

    buffer = regAddr;

    Status = XIicPs_MasterSendPolled(&Iic, &buffer, sizeof(regAddr), deviceID);
    if (Status != XST_SUCCESS) {
        printf("Failed to send I2C message1.\n");
        return XST_FAILURE;
    }
    usleep(1000);

    Status = XIicPs_MasterRecvPolled(&Iic, &buffer, 1, deviceID);
    if (Status != XST_SUCCESS) {
        printf("Failed to send I2C message2.\n");
        return XST_FAILURE;
    }
    usleep(1000);

    return (int)buffer;
}
/*******************************************************************************
* @ Function Name  : fmcLcdReset
* @ Description    : FMC Peripheral Reset
*                       bit 0: Camera Reset (Active Low)
*                       bit 1: LCD Reset (Active Low)
* @ Return         : None
*******************************************************************************/
void fmcLcdReset(void)
{
    Xil_Out32(FMC_PERI_RESET,0);
    usleep(10000);
    Xil_Out32(FMC_PERI_RESET,3);
}

/*******************************************************************************
* @ Function Name  : fmcLCD_Init
* @ Description    : FMC LCD Setting
*                       bit 0: LCD_DRV_ctrl
*                       bit 1: LCD_W_LED_ctrl
*                       bit 2: LCD_W_LED_en
*                       bit 3: LCD_dith
*                       bit 4: LCD updn
*                       bit 5: LCD_shlr
*                       bit 6: LCD_mode
* @ Return         : None
*******************************************************************************/
int fmcLCD_Init(void)
{
    Xil_Out32(FMC_LCD_CONTROL,0x63);
    return XST_SUCCESS;
}
