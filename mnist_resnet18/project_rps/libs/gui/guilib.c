
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <stdint.h>

#include "guilib.h"

int32_t surfaceUpdate(uint8_t* pData, uint32_t size)
{
	if(pData == NULL){
		return -1;
	}

	memcpy(((uint8_t *)&g_pGuiContext->hardwareAddress), pData, size);
	return  1;
}

int32_t clearAllScreen( uint32_t size)
{
	uint8_t *clearSurface;
	clearSurface = (int8_t*) malloc(size);
	if(clearSurface == NULL){
		printf("[%s:%d] clearSurface alloc fail\n", __func__, __LINE__);
		return -1;
	}
	memset (clearSurface, 0x00, size);

	memcpy(((uint8_t *)&g_pGuiContext->hardwareAddress), clearSurface, size);
	return 1;
}

int32_t initGuiContext(uint32_t hwAddr)
{
	g_pGuiContext = (PGUICONTEXT)malloc(sizeof(GUICONTEXT));
	if(g_pGuiContext == NULL){
		printf("[%s:%d] g_pGuiContext alloc fail\n", __func__, __LINE__);
		return -1;
	}

	g_pGuiContext->surface = (int8_t*) malloc (sizeof(int8_t)*LCD_X_RES*LCD_Y_RES*3);
	if(g_pGuiContext->surface == NULL){
		printf("[%s:%d] graphic surface alloc fail\n", __func__, __LINE__);
		free(g_pGuiContext);
		return -1;
	}

	g_pGuiContext->hardwareAddress = hwAddr;
	g_pGuiContext->x_res = LCD_X_RES;
	g_pGuiContext->y_res = LCD_Y_RES;
	g_pGuiContext->colorKey = RGB2COLOR(0,0,0);

	return 0;
}

void termGuiContext()
{
	if(g_pGuiContext->surface != NULL){
		free(g_pGuiContext->surface);
	}

	if(g_pGuiContext != NULL){
		free(g_pGuiContext);
	}
}
