// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <assert.h>
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <time.h>
typedef uint32_t (*fn32)(uint32_t, uint32_t, uint32_t);
typedef uint64_t (*fn64)(uint64_t, uint64_t, uint64_t);
static uint64_t tick(void) {
  struct timespec t;
  clock_gettime(CLOCK_MONOTONIC_RAW, &t);
  return 1000000000ULL * t.tv_sec + t.tv_nsec;
}
static uint64_t invoke(void *f, unsigned n, uint64_t a, uint64_t b,
                       uint64_t c) {
  return n == 0 || n == 1 || n == 4 ? ((fn32)f)(a, b, c) : ((fn64)f)(a, b, c);
}
static uint64_t oracle(unsigned n, uint64_t a, uint64_t b, uint64_t c) {
  uint64_t v = n < 4 ? a * b + c : c - a * b;
  return n == 0 || n == 1 || n == 4 ? (uint32_t)v : v;
}
int main(int argc, char **argv) {
  assert(argc == 5);
  void *handles[4];
  for (unsigned j = 0; j < 4; j++) {
    handles[j] = dlopen(argv[j + 1], RTLD_NOW);
    assert(handles[j]);
  }
  const char *names[] = {"madd32",     "madd32_rev", "madd64",
                         "madd64_rev", "msub32",     "msub64"};
  for (unsigned n = 0; n < 6; n++) {
    void *f[4];
    unsigned arms[4] = {0, 1, 2, 3};
    unsigned count = n < 4 ? 4 : 3;
    if (n >= 4) {
      arms[1] = 2;
      arms[2] = 3;
    }
    for (unsigned j = 0; j < count; j++) {
      f[j] = dlsym(handles[arms[j]], names[n]);
      assert(f[j]);
    }
    uint64_t a = 1, b = 7, c = 9;
    for (unsigned i = 0; i < 262144; i++) {
      a = a * 6364136223846793005ULL + 1;
      b = b * 2862933555777941757ULL + 3037000493ULL;
      c = c * 1442695040888963407ULL + 1;
      for (unsigned j = 0; j < count; j++)
        assert(invoke(f[j], n, a, b, c) == oracle(n, a, b, c));
    }
    uint64_t edge[] = {0,
                       1,
                       UINT32_MAX,
                       UINT64_MAX,
                       0x80000000ULL,
                       0x8000000000000000ULL,
                       0x7fffffff};
    for (unsigned i = 0; i < 7; i++)
      for (unsigned j = 0; j < 7; j++)
        for (unsigned k = 0; k < 7; k++)
          for (unsigned m = 0; m < count; m++)
            assert(invoke(f[m], n, edge[i], edge[j], edge[k]) ==
                   oracle(n, edge[i], edge[j], edge[k]));
    fprintf(stderr, "%s %llu oracle checks passed\n", names[n],
            (unsigned long long)(262144 + 343) * count);
    for (unsigned r = 0; r < 40; r++) {
      uint64_t expected = 0;
      for (unsigned j = 0; j < count; j++) {
        unsigned m = (r + j) % count;
        uint64_t a = r + 1, b = r + 7, c = r + 9, acc = 0, start = tick();
        for (unsigned i = 0; i < 1000000; i++) {
          a = a * 6364136223846793005ULL + 1;
          b = b * 2862933555777941757ULL + 3037000493ULL;
          c = c * 1442695040888963407ULL + 1;
          uint64_t v = invoke(f[m], n, a, b, c);
#ifdef DEPENDENT
          a ^= v;
#endif
          acc += v;
        }
        uint64_t end = tick();
        if (j == 0)
          expected = acc;
        else
          assert(acc == expected);
        if (r >= 8)
          printf("%s,%u,%u,%llu\n", names[n], r, arms[m],
                 (unsigned long long)(end - start));
      }
    }
  }
}
