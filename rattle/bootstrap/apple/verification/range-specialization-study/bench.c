// SPDX-License-Identifier: LicenseRef-MITNC-1.0

#include <assert.h>
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint32_t (*faff)(uint32_t, uint32_t, uint32_t);
typedef uint64_t (*fwide)(uint32_t, uint32_t, uint64_t);
typedef uint64_t (*finput)(uint32_t, uint64_t);
typedef uint32_t (*fnarrow)(uint64_t, uint32_t);
static const char *names[] = {"affine_sum",   "widened",  "widened_sub",
                              "narrow_input", "narrowed", "branch"};
static uint64_t tick(void) {
  struct timespec t;
  clock_gettime(CLOCK_MONOTONIC_RAW, &t);
  return t.tv_sec * 1000000000ULL + t.tv_nsec;
}
static uint64_t call(void *f, unsigned k, uint64_t x, uint64_t y) {
  uint32_t a = x, b = x >> 32, n = y;
  switch (k) {
  case 0:
    return ((faff)f)(a, b, n);
  case 1:
  case 2:
  case 5:
    return ((fwide)f)(a, b, y);
  case 3:
    return ((finput)f)(a, y);
  default:
    return ((fnarrow)f)(x, n);
  }
}
static uint64_t ref(unsigned k, uint64_t x, uint64_t y) {
  uint32_t a = x, b = x >> 32, n = y;
  switch (k) {
  case 0: {
    __uint128_t nn = n;
    return (uint32_t)(nn * a + (__uint128_t)b * nn * (nn ? nn - 1 : 0) / 2);
  }
  case 1:
    return (uint64_t)(uint32_t)(a + b) * y;
  case 2:
    return y * (uint64_t)(uint32_t)(a - b);
  case 3:
    return (uint64_t)a * y;
  case 4:
    return a * n;
  default:
    return (uint64_t)(a > 5 ? a : b) * y;
  }
}
int main(int argc, char **argv) {
  assert(argc == 7);
  unsigned k = atoi(argv[1]);
  assert(k < 6);
  void *f[5];
  for (int i = 0; i < 5; i++) {
    void *h = dlopen(argv[i + 2], RTLD_NOW | RTLD_LOCAL);
    assert(h);
    f[i] = dlsym(h, names[k]);
    assert(f[i]);
  }
  uint64_t x = 1, y = 5;
  for (int i = 0; i < 262144; i++) {
    x = x * 6364136223846793005ULL + 1;
    y = y * 2862933555777941757ULL + 3037000493ULL;
    for (int j = 0; j < 5; j++)
      assert(call(f[j], k, x, y) == ref(k, x, y));
  }
  uint64_t e[] = {0,
                  1,
                  2,
                  5,
                  6,
                  0x7fffffff,
                  0x80000000,
                  0xffffffff,
                  0x100000000ULL,
                  0x8000000000000000ULL,
                  ~0ULL};
  for (unsigned i = 0; i < 11; i++)
    for (unsigned j = 0; j < 11; j++)
      for (int k0 = 0; k0 < 5; k0++)
        assert(call(f[k0], k, e[i], e[j]) == ref(k, e[i], e[j]));
  fprintf(stderr, "%s %u oracle checks passed\n", names[k], 5 * (262144 + 121));
  for (unsigned r = 0; r < 40; r++) {
    uint64_t expected = 0;
    for (unsigned j = 0; j < 5; j++) {
      unsigned m = (r + j) % 5;
      uint64_t x = r + 1, y = r + 7, sum = 0, t = tick();
      for (unsigned i = 0; i < 1000000; i++) {
        x = x * 6364136223846793005ULL + 1;
        y = y * 2862933555777941757ULL + 3037000493ULL;
        uint64_t result = call(f[m], k, x, y);
#ifdef DEPENDENT
        x ^= result;
#endif
        sum += result;
      }
      uint64_t e = tick();
      if (!j)
        expected = sum;
      else
        assert(sum == expected);
      if (r >= 10)
        printf("%s,%u,%u,%llu\n", names[k], r, m, (unsigned long long)(e - t));
    }
  }
}
