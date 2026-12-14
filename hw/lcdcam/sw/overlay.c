#include <string.h>
#include "xil_cache.h"
#include "overlay.h"
#include "video.h"
#include "font8x16.h"

#define OVL ((volatile u32 *)OVL_BUFF)

static int clampi(int v, int lo, int hi) { return v < lo ? lo : (v > hi ? hi : v); }

void ovl_clear_all(void)
{
    memset((void *)OVL_BUFF, 0, (size_t)OVL_STRIDE * FB_H);
    Xil_DCacheFlushRange(OVL_BUFF, (u32)OVL_STRIDE * FB_H);
}

void ovl_fill(int x, int y, int w, int h, u32 c)
{
    int x0 = clampi(x, 0, FB_W), x1 = clampi(x + w, 0, FB_W);
    int y0 = clampi(y, 0, FB_H), y1 = clampi(y + h, 0, FB_H);
    for (int yy = y0; yy < y1; yy++) {
        volatile u32 *row = OVL + yy * FB_W;
        for (int xx = x0; xx < x1; xx++)
            row[xx] = c;
    }
}

void ovl_frame(int x, int y, int w, int h, int t, u32 c)
{
    ovl_fill(x, y, w, t, c);
    ovl_fill(x, y + h - t, w, t, c);
    ovl_fill(x, y, t, h, c);
    ovl_fill(x + w - t, y, t, h, c);
}

static void glyph(int x, int y, char ch, int scale, u32 c)
{
    if (ch < FONT_FIRST || ch > FONT_LAST)
        ch = '?';
    const u8 *g = font8x16[ch - FONT_FIRST];
    for (int r = 0; r < FONT_H; r++)
        for (int b = 0; b < FONT_W; b++)
            if (g[r] & (0x80 >> b))
                ovl_fill(x + b * scale, y + r * scale, scale, scale, c);
}

int ovl_text_w(const char *s, int scale) { return (int)strlen(s) * FONT_W * scale; }

/* Text with a 1-step black outline so it stays readable on any camera background. */
int ovl_text(int x, int y, const char *s, int scale, u32 c)
{
    int o = scale > 1 ? scale / 2 + 1 : 1;
    for (const char *p = s; *p; p++) {
        int cx = x + (int)(p - s) * FONT_W * scale;
        glyph(cx + o, y + o, *p, scale, C_BLACK);
    }
    for (const char *p = s; *p; p++)
        glyph(x + (int)(p - s) * FONT_W * scale, y, *p, scale, c);
    return ovl_text_w(s, scale);
}

void ovl_text_center(int y, const char *s, int scale, u32 c)
{
    ovl_text((FB_W - ovl_text_w(s, scale)) / 2, y, s, scale, c);
}

/* Debug view: what the accelerator sees (32x32 gray), magnified. */
void ovl_gray_image(int x, int y, const u8 *img, int w, int h, int scale)
{
    for (int r = 0; r < h; r++)
        for (int c = 0; c < w; c++) {
            u8 v = img[r * w + c];
            ovl_fill(x + c * scale, y + r * scale, scale, scale, RGBA(v, v, v, 255));
        }
}

void ovl_flush(int y, int h)
{
    y = clampi(y, 0, FB_H);
    h = clampi(h, 0, FB_H - y);
    if (h > 0)
        Xil_DCacheFlushRange(OVL_BUFF + (u32)y * OVL_STRIDE, (u32)h * OVL_STRIDE);
}
