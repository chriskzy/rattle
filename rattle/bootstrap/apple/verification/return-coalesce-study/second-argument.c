// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
uint32_t second_div32(uint32_t, uint32_t);
uint64_t second_rem64(uint64_t, uint64_t);
int main(void) {
  uint64_t x = 1, y = 7;
  for (unsigned i = 0; i < 262144; i++) {
    x = x * 6364136223846793005ULL + 1;
    y = y * 2862933555777941757ULL + 3037000493ULL;
    assert(second_div32((uint32_t)x, (uint32_t)y) == (uint32_t)y / 256);
    assert(second_rem64(x, y) == y % 0x100000000ULL);
  }
  puts("524288 independent two-argument oracle checks passed");
}
