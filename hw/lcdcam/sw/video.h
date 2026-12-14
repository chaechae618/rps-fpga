#ifndef VIDEO_H
#define VIDEO_H

#include "xil_types.h"
#include "xstatus.h"
#include "fmc.h"
#include "tp2825B.h"

#define FB_W            800
#define FB_H            480
#define CAM_STRIDE      (FB_W * 3)          /* RGB8: bytes R,G,B (Xilinx MEM_RGB8 = [23:0] B:G:R) */

/* DDR buffers (program runs from 0x0010_0000, camera frame buffer is the vendor's 0x1000_0000) */
#define OVL_BUFF        0x12000000U         /* RGBA8 overlay, 800 x 480 x 4 = 1.5 MB */
#define OVL_STRIDE      (FB_W * 4)
#define OVL_LAYER_ALPHA 256                 /* v_mix layer alpha: 256 = use per-pixel alpha fully */

int videoInit(void);

#endif
