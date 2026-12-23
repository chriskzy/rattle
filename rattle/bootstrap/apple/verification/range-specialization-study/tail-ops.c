// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <stdint.h>
#include <assert.h>
#include <stdio.h>
extern uint32_t add32(uint32_t, uint32_t);
extern uint32_t sub32(uint32_t, uint32_t);
extern uint64_t mul64(uint64_t, uint64_t);
extern int32_t signed_add(int32_t, int32_t);
static void check(uint64_t a,uint64_t b) {
  assert(add32(a,b)==(uint32_t)(a+b));
  assert(sub32(a,b)==(uint32_t)(a-b));
  assert(mul64(a,b)==(uint64_t)((__uint128_t)a*b));
  assert((uint32_t)signed_add((int32_t)a,(int32_t)b)==(uint32_t)(a+b));
}
int main(void) {
  uint64_t a=1,b=0;
  for(unsigned i=0;i<262144;i++){
    a=a*6364136223846793005ULL+1;
    b=b*2862933555777941757ULL+3037000493ULL;
    check(a,b);
  }
  uint64_t e[]={0,1,2,0x7fffffff,0x80000000,0xffffffff,0x100000000ULL,0x8000000000000000ULL,~0ULL};
  for(unsigned i=0;i<9;i++)for(unsigned j=0;j<9;j++)check(e[i],e[j]);
  puts("1048900 checks passed");
}
