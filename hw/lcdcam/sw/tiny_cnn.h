/* Minimal bare-metal driver for the tiny_cnn_axi accelerator (register map: hw/ARCHITECTURE.md 5). */
#ifndef TINY_CNN_H
#define TINY_CNN_H

#include <stdint.h>
#include "xparameters.h"

/* Base address: from xparameters.h if the generator names it this way, else the address
   assigned in hw/vivado/create_project.tcl. Check xparameters.h of your platform. */
#if defined(XPAR_TINY_CNN_0_BASEADDR)
#define TINY_CNN_BASE XPAR_TINY_CNN_0_BASEADDR
#elif defined(XPAR_TINY_CNN_AXI_0_BASEADDR)
#define TINY_CNN_BASE XPAR_TINY_CNN_AXI_0_BASEADDR
#else
#define TINY_CNN_BASE 0x40030000U   /* camera design: 0x4000_0000 is the vendor FMC register block */
#endif

#define TC_CTRL     0x000U   /* W  bit0 START, bit1 SOFT_RESET  */
#define TC_STATUS   0x004U   /* R  bit0 BUSY,  bit1 DONE        */
#define TC_CLASS    0x008U   /* R  0 rock 1 paper 2 scissors 3 none */
#define TC_LOGIT0   0x010U   /* R  int32 x4                     */
#define TC_CYCLES   0x020U   /* R  cycles of the last inference */
#define TC_IMG      0x1000U  /* W  1024 words, pixel in bits 7:0 */

#define TC_BUSY     0x1U
#define TC_DONE     0x2U

typedef struct {
    uint32_t cls;
    int32_t  logits[4];
    uint32_t cycles;
} tc_result_t;

void tc_reset(void);
int  tc_run(const uint8_t img[1024], tc_result_t *res, uint32_t timeout_polls);

#endif
