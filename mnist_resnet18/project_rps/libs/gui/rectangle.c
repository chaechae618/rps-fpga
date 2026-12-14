
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <stdint.h>

#include "guilib.h"

static int32_t clearLine(LINEELEMENT element, uint8_t *surface, int32_t mode, int32_t border)
{
	int32_t x = element.startX;
	int32_t y = element.startY;
	int32_t xLoop = 0;
	int32_t yLoop = 0;
	int32_t borderLoop = 0;
	uint32_t color = element.rectangleColor;

	if(mode){
		for(;xLoop<element.rectangleWidth; xLoop++){
			surface[(yLoop+y)*element.rectangleWidth+(xLoop+x)] = color;
			for(; borderLoop<border; borderLoop++){
				surface[(yLoop+y+borderLoop)*element.rectangleWidth+(xLoop+x+borderLoop)] = color;
			}
		}
	}
	else{
		for(;yLoop<element.rectangleHeight; yLoop++){
			for(; borderLoop<border; borderLoop++){
				surface[(yLoop+y)*element.rectangleWidth+(xLoop+x+borderLoop)] = color;
			}
		}
	}
	return 1;
}

static int32_t drawLine(LINEELEMENT element, uint8_t *surface, int32_t mode, int32_t border)
{
	int32_t x = element.startX;
	int32_t y = element.startY;
	int32_t xLoop = 0;
	int32_t yLoop = 0;
	int32_t borderLoop = 0;
	uint32_t color = element.rectangleColor;

	if(mode){
		for(;xLoop<element.rectangleWidth; xLoop++){
			surface[(yLoop+y)*element.rectangleWidth+(xLoop+x)] = color;
			for(; borderLoop<border; borderLoop++){
				surface[(yLoop+y+borderLoop)*element.rectangleWidth+(xLoop+x+borderLoop)] = color;
			}
		}
	}
	else{
		for(;yLoop<element.rectangleHeight; yLoop++){
			for(; borderLoop<border; borderLoop++){
				surface[(yLoop+y)*element.rectangleWidth+(xLoop+x+borderLoop)] = color;
			}
		}
	}

	return 1;
}

static int32_t clearRectangle(RECTANGLEELEMENT element, int32_t border)
{
	LINEELEMENT lineElement;
	int32_t x = element.startX;
	int32_t y = element.startY;
	uint32_t color = element.rectangleColor;

	lineElement.index = element.index;
	lineElement.startX = x;
	lineElement.startY = y;
	lineElement.rectangleWidth = element.rectangleWidth;
	lineElement.rectangleHeight= element.rectangleHeight;
	lineElement.rectangleColor = color;
	drawLine(lineElement, (uint8_t*)&g_pGuiContext->hardwareAddress, LINE_HORIGENTAL, border);

	lineElement.index = element.index;
	lineElement.startX = x;
	lineElement.startY = y;
	lineElement.rectangleWidth = element.rectangleWidth;
	lineElement.rectangleHeight= element.rectangleHeight;
	lineElement.rectangleColor = color;
	drawLine(lineElement, (uint8_t*)&g_pGuiContext->hardwareAddress, LINE_VERTICAL, border);

	lineElement.index = element.index;
	lineElement.startX = x+element.rectangleWidth;
	lineElement.startY = y;
	lineElement.rectangleWidth = element.rectangleWidth;
	lineElement.rectangleHeight= element.rectangleHeight;
	lineElement.rectangleColor = color;
	drawLine(lineElement, (uint8_t*)&g_pGuiContext->hardwareAddress, LINE_VERTICAL, border);

	lineElement.index = element.index;
	lineElement.startX = x;
	lineElement.startY = y+element.rectangleHeight;
	lineElement.rectangleWidth = element.rectangleWidth;
	lineElement.rectangleHeight= element.rectangleHeight;
	lineElement.rectangleColor = color;
	drawLine(lineElement, (uint8_t*)&g_pGuiContext->hardwareAddress, LINE_HORIGENTAL, border);

	return 1;
}

static int32_t drawRectangle(RECTANGLEELEMENT element, int32_t border)
{
	LINEELEMENT lineElement;
	int32_t x = element.startX;
	int32_t y = element.startY;
	uint32_t color = element.rectangleColor;

	lineElement.index = element.index;
	lineElement.startX = x;
	lineElement.startY = y;
	lineElement.rectangleWidth = element.rectangleWidth;
	lineElement.rectangleHeight= element.rectangleHeight;
	lineElement.rectangleColor = color;
	drawLine(lineElement, (uint8_t*)&g_pGuiContext->hardwareAddress, LINE_HORIGENTAL, border);

	lineElement.index = element.index;
	lineElement.startX = x;
	lineElement.startY = y;
	lineElement.rectangleWidth = element.rectangleWidth;
	lineElement.rectangleHeight= element.rectangleHeight;
	lineElement.rectangleColor = color;
	drawLine(lineElement, (uint8_t*)&g_pGuiContext->hardwareAddress, LINE_VERTICAL, border);

	lineElement.index = element.index;
	lineElement.startX = x+element.rectangleWidth;
	lineElement.startY = y;
	lineElement.rectangleWidth = element.rectangleWidth;
	lineElement.rectangleHeight= element.rectangleHeight;
	lineElement.rectangleColor = color;
	drawLine(lineElement, (uint8_t*)&g_pGuiContext->hardwareAddress, LINE_VERTICAL, border);

	lineElement.index = element.index;
	lineElement.startX = x;
	lineElement.startY = y+element.rectangleHeight;
	lineElement.rectangleWidth = element.rectangleWidth;
	lineElement.rectangleHeight= element.rectangleHeight;
	lineElement.rectangleColor = color;
	drawLine(lineElement, (uint8_t*)&g_pGuiContext->hardwareAddress, LINE_HORIGENTAL, border);

	//surfaceUpdate(, size);

	return 1;
}

PRECTANGLECONTEXT initRectangleContext(uint32_t index)
{
	PRECTANGLECONTEXT pRectangleContext;
	pRectangleContext = (PRECTANGLECONTEXT)malloc(sizeof(RECTANGLECONTEXT));
	if(pRectangleContext  == NULL){
		printf("[%s:%d] pRectangleContext alloc fail\n", __func__, __LINE__);
		return NULL;
	}

	pRectangleContext->pfnDrawRectangle = drawRectangle;
	pRectangleContext->pfnClearRectangle= clearRectangle;

	return pRectangleContext ;
}

void termRectangleContext(PRECTANGLECONTEXT pRectangleContext)
{
	if(pRectangleContext != NULL){
		free(pRectangleContext );
	}
}
