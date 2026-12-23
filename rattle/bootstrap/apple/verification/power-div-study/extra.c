// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
uint8_t rem8(uint8_t);
uint16_t rem16(uint16_t);
uint64_t div_one(uint64_t);
uint64_t rem_one(uint64_t);
int main(void) {
  for (unsigned i = 0; i < 256; i++)
    assert(rem8((uint8_t)i) == i % 7);
  for (unsigned i = 0; i < 65536; i++)
    assert(rem16((uint16_t)i) == i % 128);
  uint64_t x = 1;
  for (unsigned i = 0; i < 262144; i++) {
    x = x * 6364136223846793005ULL + 1;
    assert(div_one(x) == x);
    assert(rem_one(x) == 0);
  }
  printf("590080 checks passed\n");
}
