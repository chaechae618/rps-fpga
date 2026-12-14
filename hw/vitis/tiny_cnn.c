#include "tiny_cnn.h"
#include "xil_io.h"

#define REG(off) (TINY_CNN_BASE + (off))

void tc_reset(void)
{
    Xil_Out32(REG(TC_CTRL), 0x2U);                       /* SOFT_RESET pulse */
}

/* Load a 32x32 uint8 image, run one inference, read the results.
   Returns 0 on success, -1 if the accelerator is busy, -2 on timeout. */
int tc_run(const uint8_t img[1024], tc_result_t *res, uint32_t timeout_polls)
{
    uint32_t i, st;

    if (Xil_In32(REG(TC_STATUS)) & TC_BUSY)
        return -1;
    for (i = 0; i < 1024; i++)
        Xil_Out32(REG(TC_IMG) + 4U * i, img[i]);

    Xil_Out32(REG(TC_CTRL), 0x1U);                       /* START */
    do {
        st = Xil_In32(REG(TC_STATUS));
        if (timeout_polls-- == 0)
            return -2;
    } while (!(st & TC_DONE));

    res->cls = Xil_In32(REG(TC_CLASS)) & 0x3U;
    for (i = 0; i < 4; i++)
        res->logits[i] = (int32_t)Xil_In32(REG(TC_LOGIT0) + 4U * i);
    res->cycles = Xil_In32(REG(TC_CYCLES));
    return 0;
}
