
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <pthread.h>
#include <sys/time.h>

#include "module.h"
#include "tracex.h"
#include <stdint.h>
#include "guilib.h"


PZYNQMMAP initMmap()
{
    TRACE_INF("initMmap()\n");
	PZYNQMMAP pZynqMmap = (PZYNQMMAP)malloc(sizeof(ZYNQMMAP));
	memset( pZynqMmap, 0x00, sizeof(ZYNQMMAP));

	if(pZynqMmap == NULL){
		free(pZynqDevice);
		TRACE_ERR("mmap struct alloc error\n");
		return NULL;
	}

	pZynqMmap->page_size = sysconf(_SC_PAGE_SIZE);
	pZynqMmap->mem_alloc_size = pZynqMmap->page_size;
	pZynqMmap->fd_mem = mem_open();

	pZynqMmap->pFmcRegisterBase = create_mmap(pZynqMmap->mem_alloc_size, pZynqMmap->fd_mem, FMC_REGISTER_BASE_ADDR);
	if(pZynqMmap->pFmcRegisterBase == NULL){
		TRACE_ERR("Error mapping address FMC_REGISTER_BASE_ADDR\n");
		return NULL;
	}

    TRACE_INF("PERI_RESET\n");
    reg_write(pZynqMmap->pFmcRegisterBase, PERI_RESET, 0);

	usleep(10000);

	pZynqMmap->pCAMERA0 = create_mmap(sizeof(int)*FB_X_RES*FB_Y_RES, pZynqMmap->fd_mem, CAMERA0_BUFF_ADDR);
	if(pZynqMmap->pCAMERA0 == NULL){
		TRACE_ERR("Error mapping address AXI_CAMERA0_BASE_ADDR\n");
		return NULL;
	}

    pZynqMmap->pCAMERA1 = create_mmap(sizeof(int)*FB_X_RES*FB_Y_RES, pZynqMmap->fd_mem, CAMERA1_BUFF_ADDR);
	if(pZynqMmap->pCAMERA1 == NULL){
		TRACE_ERR("Error mapping address AXI_CAMERA1_BASE_ADDR\n");
		return NULL;
	}


	printf("  Overlay Buffer Mapping..\r\n");
	pZynqMmap->pOVERLAY0 = create_mmap(sizeof(int)*FB_X_RES*FB_Y_RES, pZynqMmap->fd_mem, OVERLAY0_BUFF_ADDR);
	if(pZynqMmap->pOVERLAY0 == NULL){
		TRACE_ERR("Error mapping address AXI_OVERLAY0_BASE_ADDR\n");
		return NULL;
	}
    {
		unsigned int rgbColor = 0x0;
		printf("  Overlay Fill Black (Magenta: 0x%x)\n", rgbColor);
		memset(pZynqMmap->pOVERLAY0, rgbColor, sizeof(int)*FB_X_RES*FB_Y_RES);
	}


	printf("  GPIO PMOD Mapping..\r\n");
	pZynqMmap->pGPIOPMOD_A = create_mmap(pZynqMmap->mem_alloc_size, pZynqMmap->fd_mem, GPIO_PMOD_A_BASE_ADDR);
	if(pZynqMmap->pGPIOPMOD_A == NULL){
		TRACE_ERR("Error mapping address GPIO_PMOD_A_BASE_ADDR\n");
		return NULL;
	}

	usleep(100000);

	
    pZynqMmap->pFbWriteTpgBase= create_mmap(pZynqMmap->mem_alloc_size, pZynqMmap->fd_mem, FB_WR_TPG_BASE_ADDR);
	if(pZynqMmap->pFbWriteTpgBase== NULL){
		TRACE_ERR("Error mapping address FB_WR_TPG_BASE_ADDR\n");
		return NULL;
	}

    pZynqMmap->pFbWriteCamBase= create_mmap(pZynqMmap->mem_alloc_size, pZynqMmap->fd_mem, FB_WR_CAM_BASE_ADDR);
	if(pZynqMmap->pFbWriteCamBase== NULL){
		TRACE_ERR("Error mapping address FB_WR_CAM_BASE_ADDR\n");
		return NULL;
	}

    pZynqMmap->pFbReadCamBase= create_mmap(pZynqMmap->mem_alloc_size, pZynqMmap->fd_mem, FB_RD_CAM_BASE_ADDR);
	if(pZynqMmap->pFbReadCamBase== NULL){
		TRACE_ERR("Error mapping address FB_RD_CAM_BASE_ADDR\n");
		return NULL;
	}
    
    pZynqMmap->pMixerBase= create_mmap(pZynqMmap->mem_alloc_size, pZynqMmap->fd_mem, MIXER_BASE_ADDR);
	if(pZynqMmap->pMixerBase== NULL){
		TRACE_ERR("Error mapping address MIXER_BASE_ADDR\n");
		return NULL;
	}
    
    pZynqMmap->pVpCscBase= create_mmap(pZynqMmap->mem_alloc_size, pZynqMmap->fd_mem, VP_CSC_BASE_ADDR);
	if(pZynqMmap->pVpCscBase== NULL){
		TRACE_ERR("Error mapping address VP_CSC_BASE_ADDR\n");
		return NULL;
	}

    pZynqMmap->pTpgBase= create_mmap(pZynqMmap->mem_alloc_size, pZynqMmap->fd_mem, TPG_BASE_ADDR);
	if(pZynqMmap->pTpgBase== NULL){
		TRACE_ERR("Error mapping address TPG_BASE_ADDR\n");
		return NULL;
	}

	pZynqMmap->pFmcTouchControlBase= create_mmap(pZynqMmap->mem_alloc_size, pZynqMmap->fd_mem, FMC_TOUCH_CONTROL_BASE_ADDR);
	if(pZynqMmap->pFmcTouchControlBase== NULL){
		TRACE_ERR("Error mapping address FMC_TOUCH_CONTROL_BASE_ADDR\n");
		return NULL;
	}

	reg_write(pZynqMmap->pFmcTouchControlBase, TOUCH_PAD_WRITE			, 0x00);
	reg_write(pZynqMmap->pFmcTouchControlBase, TOUCH_PAD_TRI			, 0x00);
	reg_write(pZynqMmap->pFmcTouchControlBase, TOUCH_PAD_FORCE_INT_VALUE, 0x00);
	usleep(1000);
	reg_write(pZynqMmap->pFmcTouchControlBase, TOUCH_PAD_WRITE			, 0x01);
	usleep(110);
	
    reg_write(pZynqMmap->pFmcRegisterBase, PERI_RESET, 7);

	usleep(5100);
	reg_write(pZynqMmap->pFmcTouchControlBase, TOUCH_PAD_WRITE			, 0x00);
	usleep(51000);
	reg_write(pZynqMmap->pFmcTouchControlBase, TOUCH_PAD_TRI			, 0x01);

    reg_write(pZynqMmap->pFmcRegisterBase, LCD_CONTROL, 0x63);

	return pZynqMmap;
}

void *videoCapture(void *arg)
{
    PZYNQDEVICE pZynqDevice = (PZYNQDEVICE)arg;
    volatile int skipFrame = 1;
	volatile int readFrameFlag  = 0;

    unsigned int *pImgData = NULL;
    unsigned long readIntervalOfGop = (int)(((float)1000/(float)pZynqDevice->fpsGop)*1000);

    volatile int readAddressCnt = 0;

    while(pZynqDevice->videoCaptureLoop){
        //pImgData = ((uint16_t*)(pZynqDevice->pZynqMmap->pCAMERA0));
        if(readFrameFlag){
            reg_write(pZynqDevice->pZynqMmap->pFbWriteCamBase, FB_BUFFER1   , CAMERA1_BUFF_ADDR);
            reg_write(pZynqDevice->pZynqMmap->pFbReadCamBase, FB_BUFFER1   , CAMERA0_BUFF_ADDR);
			pImgData = ((uint16_t*)(pZynqDevice->pZynqMmap->pCAMERA0));
		}
		else{
            reg_write(pZynqDevice->pZynqMmap->pFbWriteCamBase, FB_BUFFER1   , CAMERA0_BUFF_ADDR);
            reg_write(pZynqDevice->pZynqMmap->pFbReadCamBase, FB_BUFFER1   , CAMERA1_BUFF_ADDR);
			pImgData = ((uint16_t*)(pZynqDevice->pZynqMmap->pCAMERA1));
		}

		
        readFrameFlag = !readFrameFlag ;

        VIDEO_DATA vd;
        vd.data_len = FB_X_RES * FB_Y_RES;
        vd.width = FB_X_RES;
        vd.height = FB_Y_RES;
        vd.data = pImgData;
        gettimeofday(&vd.tv, NULL);

		if(pZynqDevice->pfnVideoNotify != NULL){
			pZynqDevice->pfnVideoNotify(&vd);
		}

        readAddressCnt ++;
        skipFrame = !skipFrame;

        usleep(readIntervalOfGop);
    }
    return NULL;
}


int deviceInit(DEVICEINIT *devInit)
{
	int nRet = 1;

	pZynqDevice = (PZYNQDEVICE)malloc(sizeof(ZYNQDEVICE));
	if(pZynqDevice == NULL){
		TRACE_ERR("deviceContext struct alloc error\n");
		return -1;
	}

	memset( pZynqDevice, 0x00, sizeof(ZYNQDEVICE));

	pZynqDevice->pZynqMmap = (PZYNQMMAP)malloc(sizeof(ZYNQMMAP));
	pZynqDevice->pZynqMmap = initMmap();
	if(pZynqDevice->pZynqMmap == NULL){
		free(pZynqDevice );
		pZynqDevice = NULL;
		TRACE_ERR("zynq Mmap error\n");
		return -1;
	}

    pZynqDevice->cameraFd = tp2825b_open();	
    tp2825b_init(pZynqDevice->cameraFd, 2, 0);

    //
    reg_write(pZynqDevice->pZynqMmap->pFbWriteCamBase, FB_CONTROL   , 0x00);
    reg_write(pZynqDevice->pZynqMmap->pFbWriteCamBase, FB_WIDTH   , 0x320);
    reg_write(pZynqDevice->pZynqMmap->pFbWriteCamBase, FB_HEIGH   , 0x1E0);
    reg_write(pZynqDevice->pZynqMmap->pFbWriteCamBase, FB_STRIDE   , 0x960);
    reg_write(pZynqDevice->pZynqMmap->pFbWriteCamBase, FB_VIDEO_FORMAT   , 0x14);
    reg_write(pZynqDevice->pZynqMmap->pFbWriteCamBase, FB_BUFFER1   , CAMERA0_BUFF_ADDR);
    reg_write(pZynqDevice->pZynqMmap->pFbWriteCamBase, FB_CONTROL   , 0x81);

    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_CONTROL, 0x00);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_IN_VIDEO_FORMAT, 0x03);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_OUT_VIDEO_FORMAT, 0x00);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_WIDTH, 0x320);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_HEIGH, 0x1E0);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COLUMN_START, 0x00);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COLUMN_END, 0x320);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_ROW_START, 0x00);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_ROW_END, 0x1E0);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_K11, 0x000012A1);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_K12, 0x00);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_K13, 0x00001CAE);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_K21, 0x000012A1);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_K22, 0x0000FC97);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_K23, 0x0000F77A);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_K31, 0x000012A1);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_K32, 0x000021CC);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_K33, 0x0);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_R, 0x00000308);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_G, 0x0000004D);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_COEFF_B, 0x000002DF);
    reg_write(pZynqDevice->pZynqMmap->pVpCscBase, CSC_CONTROL, 0x81);
    

    reg_write(pZynqDevice->pZynqMmap->pFbReadCamBase, FB_CONTROL   , 0x00);
    reg_write(pZynqDevice->pZynqMmap->pFbReadCamBase, FB_WIDTH   , 0x320);
    reg_write(pZynqDevice->pZynqMmap->pFbReadCamBase, FB_HEIGH   , 0x1E0);
    reg_write(pZynqDevice->pZynqMmap->pFbReadCamBase, FB_STRIDE   , 0x960);
    reg_write(pZynqDevice->pZynqMmap->pFbReadCamBase, FB_VIDEO_FORMAT   , 0x14);
    reg_write(pZynqDevice->pZynqMmap->pFbReadCamBase, FB_BUFFER1   , CAMERA0_BUFF_ADDR);
    // reg_write(pZynqDevice->pZynqMmap->pFbReadCamBase, FB_BUFFER1   , OVERLAY0_BUFF_ADDR);
    reg_write(pZynqDevice->pZynqMmap->pFbReadCamBase, FB_CONTROL   , 0x81);


    reg_write(pZynqDevice->pZynqMmap->pMixerBase, LAYER1+LAYER_ALPHA   , 0xFF);
    reg_write(pZynqDevice->pZynqMmap->pMixerBase, LAYER1+LAYER_START_X   , 0x0);
    reg_write(pZynqDevice->pZynqMmap->pMixerBase, LAYER1+LAYER_START_Y   , 0x0);
    reg_write(pZynqDevice->pZynqMmap->pMixerBase, LAYER1+LAYER_WIDTH   , 0x320);
    reg_write(pZynqDevice->pZynqMmap->pMixerBase, LAYER1+LAYER_STRIDE   , 0xC80);
    reg_write(pZynqDevice->pZynqMmap->pMixerBase, LAYER1+LAYER_HEIGHT   , 0x1E0);
    reg_write(pZynqDevice->pZynqMmap->pMixerBase, LAYER1+LAYER_SCALE   , 0x0);
    reg_write(pZynqDevice->pZynqMmap->pMixerBase, LAYER1+LAYER_BUFFER1   , OVERLAY0_BUFF_ADDR);

    reg_write(pZynqDevice->pZynqMmap->pMixerBase, MIXER_CONTROL   , 0x00);
    reg_write(pZynqDevice->pZynqMmap->pMixerBase, MIXER_WIDTH   , 0x320);
    reg_write(pZynqDevice->pZynqMmap->pMixerBase, MIXER_HEIGH   , 0x1E0);
    reg_write(pZynqDevice->pZynqMmap->pMixerBase, MIXER_LAYER_EN   , 0x03);
    reg_write(pZynqDevice->pZynqMmap->pMixerBase, MIXER_CONTROL   , 0x81);
    
    //
    pZynqDevice->fpsGop = 30;
	pZynqDevice->videoCaptureLoop = 1;
    nRet = pthread_create(&pZynqDevice->videoCapture_thd, NULL, videoCapture, (void *)pZynqDevice);
    if(nRet < 0)
    {
        free(pZynqDevice->pZynqMmap);
        free(pZynqDevice);
        pZynqDevice = NULL;
        TRACE_ERR("VideoCapture thread create error\n");
        return -1;
    }
	pZynqDevice->pfnVideoNotify = devInit->pfnVideoNotify;

	return nRet;
}

#ifdef __cplusplus
extern "C" {
#endif
int lcdClear(int x, int y, int width, int height) {
	int32_t xLoop, yLoop = 0;
	unsigned int *pSurfaceData = NULL;

	for(yLoop = 0; yLoop<height; yLoop++){
		for(xLoop = 0; xLoop<width; xLoop++){
			pSurfaceData = (unsigned int*)pZynqDevice->pZynqMmap->pOVERLAY0+((((yLoop+y)*FB_X_RES)+(xLoop+x)));
			*pSurfaceData = 0;
		}
	}

	return 0;
}
#ifdef __cplusplus
};
#endif
#ifdef __cplusplus
extern "C" {
#endif

int lcdDraw(LBTN_RECT objRect, unsigned int color, int thickness){
	int32_t x = objRect.sX;
	int32_t y = objRect.sY;
	int32_t xLoop = 0;
	int32_t yLoop = 0;
	unsigned int *pSurfaceData = NULL;


	for(yLoop = 0; yLoop<objRect.objH; yLoop++){
		if(yLoop < thickness || yLoop >= objRect.objH - thickness)
		{
			for(xLoop = 0; xLoop<objRect.objW; xLoop++){
				pSurfaceData = (unsigned int*)pZynqDevice->pZynqMmap->pOVERLAY0+((((yLoop+y)*FB_X_RES)+(xLoop+x)));
				*pSurfaceData = color;
			}
		}
		else
		{
			for(xLoop = 0; xLoop < thickness; xLoop++)
			{
				pSurfaceData = (unsigned int*)pZynqDevice->pZynqMmap->pOVERLAY0+((((yLoop+y)*FB_X_RES)+(xLoop+x)));
				*pSurfaceData = color;
			}
			for(xLoop = objRect.objW - thickness; xLoop < objRect.objW; xLoop++)
			{
				pSurfaceData = (unsigned int*)pZynqDevice->pZynqMmap->pOVERLAY0+((((yLoop+y)*FB_X_RES)+(xLoop+x)));
				*pSurfaceData = color;
			}
		}
	}

	return 1;
}
#ifdef __cplusplus
};
#endif
