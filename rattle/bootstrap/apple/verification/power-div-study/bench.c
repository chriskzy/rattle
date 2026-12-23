// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <assert.h>
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint32_t (*fn32)(uint32_t);
typedef uint64_t (*fn64)(uint64_t);
static uint64_t tick(void) {
  struct timespec t;
  clock_gettime(CLOCK_MONOTONIC_RAW, &t);
  return 1000000000ULL * t.tv_sec + t.tv_nsec;
}
static uint64_t oracle(uint64_t x, unsigned k) {
  switch (k) {
  case 0:
    return (uint32_t)x / 256;
  case 1:
    return x / 0x100000000ULL;
  case 2:
    return (uint32_t)x / 0x80000000U;
  case 3:
    return (uint32_t)x / 3;
  case 4:
    return (uint32_t)x % 256;
  case 5:
    return x % 0x100000000ULL;
  case 6:
    return x % 0x8000000000000000ULL;
  default:
    return x % 5;
  }
}
static int wide(unsigned k) { return k == 1 || k == 5 || k == 6 || k == 7; }
static uint64_t call(void *f, unsigned k, uint64_t x) {
  return wide(k) ? ((fn64)f)(x) : ((fn32)f)(x);
}
int main(int argc, char **argv) {
  assert(argc == 4);
  unsigned k = (unsigned)atoi(argv[1]);
  char *names[] = {"div32", "div64", "div32_edge", "div32_nonpower",
                   "rem32", "rem64", "rem64_edge", "rem64_nonpower"};
  void *f[3] = {0};
  char path[2048];
  unsigned n = 0;
#ifndef ALL_BASELINES
  if (k < 4)
#endif
  {
    snprintf(path, sizeof(path), "%s/%s-base.dylib", argv[2], names[k]);
    void *h = dlopen(path, RTLD_NOW);
    assert(h);
    f[n++] = dlsym(h, names[k]);
  }
  snprintf(path, sizeof(path), "%s/%s-opt.dylib", argv[2], names[k]);
  void *h = dlopen(path, RTLD_NOW);
  assert(h);
  f[n++] = dlsym(h, names[k]);
  h = dlopen(argv[3], RTLD_NOW);
  assert(h);
  f[n++] = dlsym(h, names[k]);
  for (unsigned j = 0; j < n; j++)
    assert(f[j]);
  uint64_t count = 0, x = 1;
  for (unsigned i = 0; i < 262144; i++) {
    x = x * 6364136223846793005ULL + 1;
    for (unsigned j = 0; j < n; j++) {
      assert(call(f[j], k, x) == oracle(x, k));
      count++;
    }
  }
  for (unsigned b = 0; b < 64; b++) {
    uint64_t v = 1ULL << b;
    for (int delta = -1; delta <= 1; delta++)
      for (unsigned j = 0; j < n; j++) {
        assert(call(f[j], k, v + delta) == oracle(v + delta, k));
        count++;
      }
  }
  fprintf(stderr, "%s %llu oracle checks passed\n", names[k],
          (unsigned long long)count);
  for (unsigned r = 0; r < 36; r++) {
    uint64_t expected = 0;
    for (unsigned j = 0; j < n; j++) {
      unsigned m = (r + j) % n;
      uint64_t acc = 0, x = r + 1, t = tick();
      for (unsigned i = 0; i < 1000000; i++) {
        x = x * 6364136223846793005ULL + 1;
#ifdef DEPENDENT
        x ^= call(f[m], k, x);
        acc += x;
#else
        acc += call(f[m], k, x);
#endif
      }
      uint64_t e = tick();
      if (!j)
        expected = acc;
      else
        assert(expected == acc);
      if (r >= 6)
        printf("%s,%u,%u,%llu\n", names[k], r, m, (unsigned long long)(e - t));
    }
  }
}
