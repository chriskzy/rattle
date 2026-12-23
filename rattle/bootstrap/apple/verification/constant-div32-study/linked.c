// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <stdint.h>
#include <assert.h>
extern uint32_t div_3(uint32_t);
extern uint32_t rem_5(uint32_t);
int main(void) {assert(div_3(UINT32_MAX)==UINT32_MAX/3); assert(rem_5(UINT32_MAX)==UINT32_MAX%5);}
