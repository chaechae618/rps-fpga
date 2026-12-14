
#ifndef __INFERENCE_H__
#define __INFERENCE_H__

#include <pthread.h>
#include "module.h"

// Font
#include <ft2build.h>
#include FT_FREETYPE_H

#ifdef __cplusplus
extern "C" {
#endif

#define ROI_IMG_WIDTH  800
#define ROI_IMG_HEIGHT 480

typedef void (*PFNINFERENCENOTIFY)(float* result_box);

typedef struct _tInference{
	int captureLoop;
	int isCapture;
	int isElevatorEM;
	int isElevatorCheck;
	pthread_t capture_thd;
	PFNINFERENCENOTIFY pfnInferenceNotify;
}INFERENCE, *PINFERENCE;
PINFERENCE pInference;

typedef struct _tFont{
    FT_Library    library;
    FT_Face       face;
    FT_GlyphSlot  slot;
}DETECTFONT, *PDETECTFONT;
PDETECTFONT pDetectFont;

void videoCaptureCallback(VIDEO_DATA *pdata);
int initInference(PFNINFERENCENOTIFY pfnInferenceReusltNotify);
int termInference();

#ifdef __cplusplus
}
#endif

#endif //__INFERENCE_H__
