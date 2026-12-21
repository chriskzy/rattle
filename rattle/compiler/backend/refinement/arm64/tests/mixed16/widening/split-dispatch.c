// SPDX-License-Identifier: Apache-2.0
#include <stdint.h>

extern uint32_t f16_normal(uint16_t), f16_special(uint16_t);
extern uint32_t f16_sub0(uint16_t), f16_sub1(uint16_t), f16_sub2(uint16_t), f16_sub3(uint16_t);
uint32_t rattle_f16_to_f32_bits(uint16_t u) {
    unsigned e = (u >> 10) & 31u, f = u & 1023u;
    if (e == 31) return f16_special(u);
    if (e) return f16_normal(u);
    if (f >= 128) return f16_sub0(u);
    if (f >= 16) return f16_sub1(u);
    if (f >= 2) return f16_sub2(u);
    return f16_sub3(u);
}
