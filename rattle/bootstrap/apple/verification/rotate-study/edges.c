// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
static uint64_t rot(uint64_t x,unsigned w,unsigned k){
  uint64_t mask=w==64?~0ULL:((1ULL<<w)-1);
  x&=mask;k%=w;return k?((x>>k)|(x<<(w-k)))&mask:x;
}
#include "edges.inc"
extern uint32_t dyn32(uint32_t,uint32_t);
extern uint8_t dyn8(uint8_t,uint32_t);
int main(void) {
  for(uint64_t i=0;i<65536;i++){
    check(i);
    for(uint32_t k=0;k<64;k++){
      assert(dyn32(i,k)==rot(i,32,k));
      assert(dyn8(i,k)==rot(i,8,(8-k%8)%8));
    }
  }
  uint64_t x=1;
  for(unsigned i=0;i<262144;i++){
    x=x*6364136223846793005ULL+1;check(x);
    uint32_t k=(uint32_t)(x>>32);
    assert(dyn32(x,k)==rot((uint32_t)x,32,k));
    assert(dyn8(x,k)==rot((uint8_t)x,8,(8-k%8)%8));
  }
  puts("19398656 edge and dynamic oracle checks passed");
}
