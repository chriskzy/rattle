// SPDX-License-Identifier: LicenseRef-MITNC-1.0
// Copyright (c) 2026 Chris Keasey
// Scope and prior permissions: see RATTLED.md.

#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static uint32_t bits(float value) {
    uint32_t out;
    memcpy(&out, &value, sizeof out);
    return out;
}

int main(void) {
    volatile float a = 0x1.000002p0f;
    volatile float b = 0x1.fffffcp-1f;
    float separate = a * b - 1.0f;
    float fused = fmaf(a, b, -1.0f);
    printf("separate=%08x fused=%08x\n", bits(separate), bits(fused));
    return bits(separate) != 0u || bits(fused) != 0xa8800000u;
}
