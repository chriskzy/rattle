// SPDX-License-Identifier: Apache-2.0
#include <float.h>
#include <inttypes.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

_Static_assert(sizeof(float) == 4 && FLT_RADIX == 2 &&
  FLT_MANT_DIG == 24 && FLT_MAX_EXP == 128 && FLT_MIN_EXP == -125,
  "requires IEEE binary32");
extern uint32_t rattle_f16_to_f32_bits(uint16_t);

static uint32_t reference(uint16_t u) {
    unsigned exp = (u / 1024u) % 32u;
    unsigned frac = u % 1024u;
    int neg = u >= 0x8000;
    if (exp == 31 && frac)
        return (neg ? UINT32_C(0x80000000) : 0) | UINT32_C(0x7fc00000) |
            (uint32_t)(frac * 8192u);
    float magnitude = exp == 31 ? INFINITY : exp == 0 ?
        ldexpf((float)frac, -24) : ldexpf((float)(1024u + frac), (int)exp - 25);
    float y = copysignf(magnitude, neg ? -1.0f : 1.0f);
    uint32_t out;
    memcpy(&out, &y, sizeof out);
    return out;
}

int main(void) {
    unsigned normal = 0, zeros = 0, subnormal = 0, inf = 0, nan = 0;
    for (uint32_t u = 0; u < 65536; ++u) {
        unsigned exp = (u / 1024u) % 32u, frac = u % 1024u;
        if (exp == 31) { if (frac) ++nan; else ++inf; }
        else if (exp == 0) { if (frac) ++subnormal; else ++zeros; }
        else ++normal;
        uint32_t want = reference((uint16_t)u), got = rattle_f16_to_f32_bits((uint16_t)u);
        if (want != got) {
            fprintf(stderr, "%04" PRIx32 ": %08" PRIx32 " != %08" PRIx32 "\n", u, got, want);
            return 1;
        }
    }
    printf("65536 bit patterns match: %u normal, %u zero, %u subnormal, %u infinity, %u NaN\n",
        normal, zeros, subnormal, inf, nan);
}
