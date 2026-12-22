// SPDX-License-Identifier: Apache-2.0
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
extern void candidate_signed(const uint32_t *, uint32_t *);
extern void candidate_unsigned(const uint32_t *, uint32_t *);
static uint32_t state = UINT32_C(0x12345678);
static uint32_t next(void) {
    state ^= state << 13; state ^= state >> 17; state ^= state << 5;
    return state;
}
static uint32_t bits(float f) { uint32_t b; memcpy(&b, &f, 4); return b; }
int main(void) {
    uint32_t inputs[4], sg[4], ug[4];
    const uint32_t edge[] = {0, 1, UINT32_MAX, 0x80000000, 0x7fffffff,
        16777215, 16777216, 16777217, 16777219, 0xfffffff0};
    for (unsigned n=0; n<131072; n++) {
        for (unsigned j=0;j<4;j++) inputs[j] = n<10 ? edge[(n+j)%10] : next();
        candidate_signed(inputs,sg); candidate_unsigned(inputs,ug);
        for (unsigned j=0;j<4;j++) {
            int32_t s; memcpy(&s, &inputs[j], 4);
            if (sg[j]!=bits((float)s) || ug[j]!=bits((float)inputs[j])) return 1;
        }
    }
    printf("MIR-selected native candidate: 1048576 scalar-oracle lane checks passed\n");
    return 0;
}
