// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <assert.h>
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <time.h>
typedef uint32_t (*fn)(uint32_t, uint32_t, uint32_t);
static uint64_t tick(void) {
  struct timespec t;
  clock_gettime(CLOCK_MONOTONIC_RAW, &t);
  return 1000000000ULL * t.tv_sec + t.tv_nsec;
}
static uint32_t exact(uint32_t a, uint32_t d, uint32_t n) {
  __uint128_t nn = n;
  return (uint32_t)(nn * a + (__uint128_t)d * nn * (nn ? nn - 1 : 0) / 2);
}
static uint32_t loop(uint32_t a, uint32_t d, uint32_t n) {
  uint32_t sum = 0;
  for (uint32_t i = 0; i < n; i++) {
    sum += a;
    a += d;
  }
  return sum;
}
int main(int argc, char **argv) {
  assert(argc == 4);
  void *h = dlopen(argv[1], RTLD_NOW), *s = dlopen(argv[2], RTLD_NOW),
       *j = dlopen(argv[3], RTLD_NOW);
  assert(h && s && j);
  fn f[5] = {(fn)dlsym(h, "affine_sum"), (fn)dlsym(s, "affine_sum"),
             (fn)dlsym(j, "affine_formula"), (fn)dlsym(j, "affine_split"),
             (fn)dlsym(j, "affine_loop")};
  for (unsigned k = 0; k < 5; k++)
    assert(f[k]);
  uint64_t x = 1, y = 7;
  for (unsigned i = 0; i < 262144; i++) {
    x = x * 6364136223846793005ULL + 1;
    y = y * 2862933555777941757ULL + 3037000493ULL;
    uint32_t a = (uint32_t)x, d = (uint32_t)(x >> 32), n = (uint32_t)y;
    for (unsigned k = 0; k < 5; k++) {
      assert(f[k](a, d, n) == exact(a, d, n));
      if (i < 16384)
        assert(f[k](a, d, n % 1024) == loop(a, d, n % 1024));
    }
  }
  uint32_t edge[] = {0, 1, 2, 3, 0x7fffffff, 0x80000000, 0xffffffff};
  for (unsigned a = 0; a < 7; a++)
    for (unsigned d = 0; d < 7; d++)
      for (unsigned n = 0; n < 7; n++)
        for (unsigned k = 0; k < 5; k++)
          assert(f[k](edge[a], edge[d], edge[n]) ==
                 exact(edge[a], edge[d], edge[n]));
  fprintf(stderr, "%u oracle checks passed\n", (262144 + 16384 + 343) * 5);
  for (unsigned r = 0; r < 40; r++) {
    uint64_t expected = 0;
    for (unsigned k = 0; k < 5; k++) {
      unsigned arm = (r + k) % 5;
      uint64_t x = r + 1, y = r + 7, sum = 0, start = tick();
      for (unsigned i = 0; i < 1000000; i++) {
        x = x * 6364136223846793005ULL + 1;
        y = y * 2862933555777941757ULL + 3037000493ULL;
        uint32_t result = f[arm]((uint32_t)x, (uint32_t)(x >> 32), (uint32_t)y);
        x ^= result;
        sum += result;
      }
      uint64_t end = tick();
      if (!k)
        expected = sum;
      else
        assert(sum == expected);
      if (r >= 10)
        printf("%u,%u,%llu\n", r, arm, (unsigned long long)(end - start));
    }
  }
}
