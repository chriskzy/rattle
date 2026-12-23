// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <assert.h>
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint32_t (*u32fn)(uint32_t);
typedef uint64_t (*u64fn)(uint64_t);
static uint64_t tick(void) {
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC_RAW, &ts);
  return ts.tv_sec * 1000000000ULL + ts.tv_nsec;
}
int main(int argc, char **argv) {
  assert(argc == 4);
  void *hs[3];
  for (int k = 0; k < 3; k++) {
    hs[k] = dlopen(argv[k + 1], RTLD_NOW);
    assert(hs[k]);
  }
  const char *names[6] = {"add32", "sub32", "mul32", "add64", "sub64", "mul64"};
  for (int n = 0; n < 6; n++)
    for (int round = 0; round < 36; round++) {
      uint64_t oracle = 0;
      for (int j = 0; j < 3; j++) {
        int k = (round + j) % 3;
        void *f = dlsym(hs[k], names[n]);
        assert(f);
        uint64_t a = round + 1, acc = 0, t = tick();
        if (n < 3) {
          for (unsigned i = 0; i < 1000000; i++) {
            a = (uint32_t)a * 1664525u + 1013904223u;
            a ^= ((u32fn)f)((uint32_t)a);
            acc += a;
          }
        } else {
          for (unsigned i = 0; i < 1000000; i++) {
            a = a * 6364136223846793005ULL + 1;
            a ^= ((u64fn)f)(a);
            acc += a;
          }
        }
        uint64_t e = tick();
        if (!j)
          oracle = acc;
        else
          assert(acc == oracle);
        if (round >= 6)
          printf("%s,%d,%d,%llu\n", names[n], round, k,
                 (unsigned long long)(e - t));
      }
    }
}
