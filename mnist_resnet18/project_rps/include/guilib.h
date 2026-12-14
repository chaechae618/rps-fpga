
#include <stdint.h>

#define LCD_X_RES 800
#define LCD_Y_RES 480

#define RGB2COLOR(r, g, b) ((((r>>3)<<11) | ((g>>2)<<5) | (b>>3)))
//#define RGB2COLOR(r, g, b) ((((r)<<11) | ((g)<<5) | (b)))

/*
 * GUI Lib
 */
typedef struct _guiRect{
	uint32_t sX;
	uint32_t sY;
	uint32_t objW;
	uint32_t objH;
}LBT_RECT;

typedef struct _guicontext{
	uint32_t hardwareAddress;
	uint16_t *surface;
	int32_t x_res;
	int32_t y_res;
	uint32_t colorKey;
}GUICONTEXT, *PGUICONTEXT;
PGUICONTEXT g_pGuiContext;

int32_t surfaceUpdate(uint8_t* pData, uint32_t size);
int32_t clearAllScreen( uint32_t size);
int32_t initGuiContext(uint32_t hwAddr);
void termGuiContext();

/*
 * Rectangle
 */
enum LINE_MODE {
	LINE_HORIGENTAL = 0,
	LINE_VERTICAL,
};

typedef struct _lineelement{
	uint32_t index;
	uint32_t startX;
	uint32_t startY;
	uint32_t rectangleWidth;
	uint32_t rectangleHeight;
	uint32_t rectangleColor;
}LINEELEMENT;

typedef struct _rectangleelement{
	uint32_t index;
	uint32_t startX;
	uint32_t startY;
	uint32_t rectangleWidth;
	uint32_t rectangleHeight;
	uint32_t rectangleColor;
	uint8_t rectangleOption;
	int8_t rectangleHeaderText[1024];
}RECTANGLEELEMENT;

typedef int32_t (*PFNDRAWRECTANGLE)(RECTANGLEELEMENT element, int32_t border);
typedef int32_t (*PFNCLEARRECTANGLE)(RECTANGLEELEMENT element,int32_t border);

typedef struct _rectanglecontext{
	PFNDRAWRECTANGLE pfnDrawRectangle;
	PFNCLEARRECTANGLE pfnClearRectangle;
}RECTANGLECONTEXT, *PRECTANGLECONTEXT;

PRECTANGLECONTEXT initRectangleContext(uint32_t index);
void termRectangleContext(PRECTANGLECONTEXT pRectangleContext);
