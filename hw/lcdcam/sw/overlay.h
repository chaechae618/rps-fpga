/* Drawing on the RGBA8 mixer overlay (video.h OVL_BUFF), shown on top of the camera image. */
#ifndef OVERLAY_H
#define OVERLAY_H

#include "xil_types.h"

/* RGBA8 memory word = A:B:G:R (Xilinx XVIDC_CSF_MEM_RGBA8) */
#define RGBA(r, g, b, a)  (((u32)(a) << 24) | ((u32)(b) << 16) | ((u32)(g) << 8) | (u32)(r))
#define C_CLEAR   RGBA(0, 0, 0, 0)          /* transparent: camera shows through */
#define C_WHITE   RGBA(255, 255, 255, 255)
#define C_BLACK   RGBA(0, 0, 0, 255)
#define C_GREEN   RGBA(0, 255, 0, 255)
#define C_RED     RGBA(255, 40, 40, 255)
#define C_YELLOW  RGBA(255, 220, 0, 255)
#define C_PANEL   RGBA(0, 0, 0, 140)        /* half-transparent dark background for text */

void ovl_clear_all(void);
void ovl_fill(int x, int y, int w, int h, u32 c);           /* draws into the cached buffer */
void ovl_frame(int x, int y, int w, int h, int t, u32 c);   /* rectangle outline, thickness t */
int  ovl_text(int x, int y, const char *s, int scale, u32 c);    /* returns width in pixels */
int  ovl_text_w(const char *s, int scale);
void ovl_text_center(int y, const char *s, int scale, u32 c);
void ovl_gray_image(int x, int y, const u8 *img, int w, int h, int scale);
void ovl_flush(int y, int h);                               /* write rows y..y+h-1 to DDR */

#endif
