/*
 * Rock-Paper-Scissors on the AI Starter Kit: FMC camera -> DDR -> tiny_cnn accelerator (PL) -> LCD.
 *
 *   camera (TP2825B, vendor pipeline) writes 800x480 RGB8 frames to CAM_IMG_BUFF (DDR)
 *   ARM: green box ROI (300,128) 224x224 -> gray -> 7x7 block mean -> 32x32 uint8
 *        (= rps/common.py + hw/tiny_cnn.py preprocessing: ROI -> gray -> INTER_AREA 32x32)
 *   PL : tiny_cnn_axi (0x4003_0000, 50 MHz) -> class + 4 logits
 *   ARM: game logic (same rules as the PC demo / project_rps), drawn on the mixer overlay layer
 *
 * UART (115200) also prints every round and a status line every 2 s.
 */
#include <stdio.h>
#include <string.h>
#include "xil_cache.h"
#include "xil_printf.h"
#include "xiltimer.h"
#include "sleep.h"
#include "video_regs.h"
#include "video.h"
#include "overlay.h"
#include "tiny_cnn.h"

/* ---- inference box (same as the MNIST/RPS board app and the PC demo) */
#define BOX_X   300
#define BOX_Y   128
#define BOX_W   224
#define NET_IN  32
#define BLOCK   (BOX_W / NET_IN)            /* 7 */

/* ---- decision rules */
#define NONE        3
#define CONF_MARGIN 20000                   /* top1-top2 logit gap; ~1.2 nats (1 nat = 17084) */
#define STABLE_MS   500                     /* same confident class this long = gesture played */
#define FRAME_MS    33

static const char *MOVE[4] = { "ROCK", "PAPER", "SCISSORS", "-" };
static const char *RESULT_TXT[3] = { "DRAW", "YOU WIN!", "YOU LOSE" };
static const u32   RESULT_COL[3] = { C_WHITE, C_GREEN, C_RED };

static u8 net_img[NET_IN * NET_IN];

static u32 now_ms(void)
{
    XTime t;
    XTime_GetTime(&t);
    return (u32)(t / ((COUNTS_PER_SECOND) / 1000U));    /* BSP macro has no parentheses */
}

/* ROI of the current camera frame -> 32x32 gray (block mean, rounded like cv2 INTER_AREA). */
static void grab_net_input(void)
{
    const u32 roi_addr = CAM_IMG_BUFF + (u32)BOX_Y * CAM_STRIDE;
    Xil_DCacheInvalidateRange(roi_addr, (u32)BOX_W * CAM_STRIDE);   /* frame written by PL DMA */
    const u8 *frame = (const u8 *)CAM_IMG_BUFF;

    for (int by = 0; by < NET_IN; by++)
        for (int bx = 0; bx < NET_IN; bx++) {
            u32 sum = 0;
            for (int y = 0; y < BLOCK; y++) {
                const u8 *p = frame + (u32)(BOX_Y + by * BLOCK + y) * CAM_STRIDE
                                    + (u32)(BOX_X + bx * BLOCK) * 3;
                for (int x = 0; x < BLOCK; x++, p += 3)
                    sum += (77U * p[0] + 150U * p[1] + 29U * p[2] + 128U) >> 8;   /* R,G,B */
            }
            net_img[by * NET_IN + bx] = (u8)((sum + BLOCK * BLOCK / 2) / (BLOCK * BLOCK));
        }
}

/* class if confident, -1 otherwise; margin returned for display */
static int decide(const tc_result_t *r, int *margin)
{
    int a = 0, b = -1;
    for (int k = 1; k < 4; k++)
        if (r->logits[k] > r->logits[a]) a = k;
    for (int k = 0; k < 4; k++)
        if (k != a && (b < 0 || r->logits[k] > r->logits[b])) b = k;
    *margin = r->logits[a] - r->logits[b];
    return *margin >= CONF_MARGIN ? a : -1;
}

/* ---------------------------------------------------------------- screen layout */
static int score[3];        /* draw, win, lose */

static void draw_static(void)
{
    ovl_clear_all();
    ovl_text_center(10, "ROCK PAPER SCISSORS", 3, C_YELLOW);
    ovl_frame(BOX_X - 4, BOX_Y - 4, BOX_W + 8, BOX_W + 8, 4, C_GREEN);
    ovl_text(110, 150, "YOU", 3, C_WHITE);
    ovl_text(626, 150, "CPU", 3, C_WHITE);
    ovl_text(20, 300, "AI input", 1, C_WHITE);
    ovl_flush(0, FB_H);
}

static void draw_score(void)
{
    char s[48];
    snprintf(s, sizeof(s), "WIN %d  LOSE %d  DRAW %d", score[1], score[2], score[0]);
    ovl_fill(0, 62, FB_W, 34, C_CLEAR);
    ovl_text_center(64, s, 2, C_WHITE);
    ovl_flush(62, 34);
}

static void draw_moves(int you, int cpu)
{
    ovl_fill(0, 196, BOX_X - 6, 60, C_CLEAR);
    ovl_fill(BOX_X + BOX_W + 6, 196, FB_W - (BOX_X + BOX_W + 6), 60, C_CLEAR);
    if (you >= 0) {
        ovl_text((BOX_X - 6 - ovl_text_w(MOVE[you], 3)) / 2, 200, MOVE[you], 3, C_YELLOW);
        int rx = BOX_X + BOX_W + 6;
        ovl_text(rx + (FB_W - rx - ovl_text_w(MOVE[cpu], 3)) / 2, 200, MOVE[cpu], 3, C_YELLOW);
    }
    ovl_flush(196, 60);
}

static void draw_bottom(const char *s, u32 c, int scale)
{
    ovl_fill(0, 396, FB_W, 84, C_CLEAR);
    ovl_text_center(404, s, scale, c);
    ovl_flush(396, 84);
}

static int shown_live = -2;
static void draw_live(int cls, int margin)
{
    char s[32];
    if (cls == shown_live)
        return;
    shown_live = cls;
    ovl_fill(BOX_X - 4, BOX_Y + BOX_W + 6, BOX_W + 8, 34, C_CLEAR);
    if (cls >= 0) snprintf(s, sizeof(s), "%s %d.%d", MOVE[cls], margin / 17084, (margin % 17084) * 10 / 17084);
    else          snprintf(s, sizeof(s), "...");
    ovl_text(BOX_X, BOX_Y + BOX_W + 8, s, 2, C_WHITE);
    ovl_flush(BOX_Y + BOX_W + 6, 34);
}

static void draw_input_view(void)
{
    ovl_gray_image(20, 320, net_img, NET_IN, NET_IN, 4);     /* 128x128 at (20,320) */
    ovl_flush(320, NET_IN * 4);
}

/* ---------------------------------------------------------------- main */
int main(void)
{
    Xil_ICacheEnable();
    Xil_DCacheEnable();
    printf("\r\n==== RPS camera game (tiny_cnn accelerator @ 0x%08x) ====\r\n", (unsigned)TINY_CNN_BASE);

    if (videoInit() != 0)
        printf("video init reported an error - continuing\r\n");
    tc_reset();

    draw_static();
    draw_score();
    draw_moves(-1, 0);
    draw_bottom("SHOW YOUR HAND", C_WHITE, 3);

    int last = -2, wait_release = 0, frames = 0;
    u32 since = now_ms(), t_stat = since;
    tc_result_t r;

    while (1) {
        u32 t0 = now_ms();
        grab_net_input();
        if (tc_run(net_img, &r, 1000000U) != 0) {
            printf("accelerator error (check bitstream / address 0x%08x)\r\n", (unsigned)TINY_CNN_BASE);
            usleep(500000);
            continue;
        }
        int margin, cls = decide(&r, &margin);
        draw_live(cls, margin);
        if ((frames++ & 3) == 0)
            draw_input_view();

        if (cls != last) { last = cls; since = t0; }
        u32 held = t0 - since;

        if (wait_release) {
            if (cls == NONE && held >= STABLE_MS) {
                wait_release = 0;
                draw_moves(-1, 0);
                draw_bottom("SHOW YOUR HAND", C_WHITE, 3);
            }
        } else if (cls >= 0 && cls != NONE && held >= STABLE_MS) {
            int cpu = (int)((t0 ^ (t0 >> 5) ^ (u32)r.logits[0]) % 3U);
            int res = (cls - cpu + 3) % 3;          /* 0 draw, 1 win, 2 lose */
            score[res]++;
            draw_moves(cls, cpu);
            draw_bottom(RESULT_TXT[res], RESULT_COL[res], 4);
            draw_score();
            printf("[RPS] you %-8s cpu %-8s -> %-8s (W%d L%d D%d)\r\n",
                   MOVE[cls], MOVE[cpu], RESULT_TXT[res], score[1], score[2], score[0]);
            wait_release = 1;
        }

        if (t0 - t_stat >= 2000) {
            printf("status: guess %-8s margin %6d  logits [%d %d %d %d]  hw %u cycles\r\n",
                   cls >= 0 ? MOVE[cls] : "...", margin,
                   (int)r.logits[0], (int)r.logits[1], (int)r.logits[2], (int)r.logits[3],
                   (unsigned)r.cycles);
            t_stat = t0;
        }

        u32 dt = now_ms() - t0;
        if (dt < FRAME_MS)
            usleep((FRAME_MS - dt) * 1000U);
    }
    return 0;
}
