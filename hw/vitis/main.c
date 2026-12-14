/*
 * Board verification of the tiny_cnn accelerator (bare-metal, ARM Cortex-A9).
 * Runs the 20 golden test vectors through the PL accelerator, compares class + all 4 logits
 * with the bit-exact golden model, and prints a report on the UART (Tera Term 115200).
 *
 * Expected end of the log:  "RESULT: 20/20 bit-exact  ->  PASS"
 */
#include <stdio.h>
#include <string.h>
#include "xil_cache.h"
#include "xil_printf.h"
#include "xiltimer.h"         /* XTime, XTime_GetTime, COUNTS_PER_SECOND (Vitis 2025.x BSP) */
#include "tiny_cnn.h"
#include "tiny_cnn_vectors.h"

#define FCLK_MHZ  83.333           /* PL clock set in the block design */

static const char *CLS[4] = { "rock", "paper", "scissors", "none" };

int main(void)
{
    int n, k, pass = 0, correct = 0;
    tc_result_t r;
    XTime t0, t1;

    /* Works with the "Empty Application" template (no platform.c): the BSP already set up the
       UART; only enable the caches like init_platform() would. The accelerator's AXI region is
       mapped as device memory by the standalone MMU table, so register access is uncached. */
    Xil_ICacheEnable();
    Xil_DCacheEnable();
    xil_printf("\r\n==== Tiny CNN accelerator board test (base 0x%08x) ====\r\n",
               (unsigned)TINY_CNN_BASE);
    tc_reset();

    for (n = 0; n < TV_COUNT; n++) {
        int ok = 1;

        XTime_GetTime(&t0);
        int rc = tc_run(tv[n].pixels, &r, 10000000U);
        XTime_GetTime(&t1);
        if (rc != 0) {
            xil_printf("%s: ERROR %d (accelerator %s)\r\n", tv[n].name, rc,
                       rc == -1 ? "busy" : "timeout - check clock/reset/address");
            continue;
        }

        if (r.cls != tv[n].cls) ok = 0;
        for (k = 0; k < 4; k++)
            if (r.logits[k] != tv[n].logits[k]) ok = 0;
        pass += ok;
        correct += (strcmp(CLS[r.cls], tv[n].label) == 0);

        /* XTime counts at CPU_CLK/2 (COUNTS_PER_SECOND) */
        unsigned us = (unsigned)((t1 - t0) * 1000000ULL / (COUNTS_PER_SECOND));  /* BSP macro has no parentheses */
        xil_printf("%s  label %-8s  hw %-8s  golden %-8s  logits [%d %d %d %d]  "
                   "%u cycles (%u us @%d MHz)  total %u us  %s\r\n",
                   tv[n].name, tv[n].label, CLS[r.cls], CLS[tv[n].cls],
                   (int)r.logits[0], (int)r.logits[1], (int)r.logits[2], (int)r.logits[3],
                   (unsigned)r.cycles, (unsigned)(r.cycles / FCLK_MHZ), (int)FCLK_MHZ,
                   us, ok ? "BIT-EXACT" : "*** MISMATCH ***");
        if (!ok)
            xil_printf("        golden logits [%d %d %d %d]\r\n",
                       (int)tv[n].logits[0], (int)tv[n].logits[1],
                       (int)tv[n].logits[2], (int)tv[n].logits[3]);
    }

    xil_printf("\r\nRESULT: %d/%d bit-exact  ->  %s\r\n", pass, TV_COUNT,
               pass == TV_COUNT ? "PASS" : "FAIL");
    xil_printf("(classification vs true label: %d/%d - model accuracy, not a HW check)\r\n",
               correct, TV_COUNT);

    Xil_DCacheDisable();
    Xil_ICacheDisable();
    return 0;
}
