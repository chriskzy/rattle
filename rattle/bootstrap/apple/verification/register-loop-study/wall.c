// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <stdint.h>
extern uint32_t raw_loop(uint32_t seed);
int main(void) {uint32_t seed=0x98765432,acc=0; for(unsigned i=0;i<1000000;i+=8){acc+=raw_loop(seed); seed+=8u*0x9e3779b9u;}return acc==0x8cf2ec00?37:1;}
