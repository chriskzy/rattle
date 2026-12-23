// SPDX-License-Identifier: Apache-2.0
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
extern uint64_t at_zero(uint64_t), at_limit(uint64_t), left_known(uint64_t), reuse_count(uint64_t);
extern uint64_t wrap_count(uint64_t,uint32_t);
extern uint32_t narrow_unchanged(uint32_t);
int main(void) {
  uint64_t v = UINT64_C(478963) ^ UINT64_MAX;
  const uint32_t n[] = {0, 1, 31, 32, 63, 64, 65, 255, UINT32_MAX};
  for (unsigned i = 0; i < 65536; ++i) {
    v = v * UINT64_C(6364136223846793005) + UINT64_C(1442695040888963407);
    assert(at_zero(v) == v);
    assert(at_limit(v) == v >> 63);
    assert(left_known(v) == v << 17);
    assert(reuse_count(v) == ((v >> 8) ^ 8));
    assert(narrow_unchanged((uint32_t)v) == (uint32_t)v >> 31);
    for (unsigned k = 0; k < sizeof n / sizeof n[0]; ++k) assert(wrap_count(v,n[k]) == v >> (n[k] & 63));
  }
  puts("917504 matched unsigned shift results");
}
