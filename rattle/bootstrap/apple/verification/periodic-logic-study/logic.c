// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
extern uint32_t a32(uint32_t),o32(uint32_t),e32(uint32_t);
extern uint64_t a64(uint64_t),o64(uint64_t),e64(uint64_t),sparse(uint64_t),rem8(uint32_t),rem16(uint32_t),left_used(uint64_t,uint64_t),both_used(uint64_t);
int main(void){uint64_t x=1,y=~0ULL;for(unsigned i=0;i<131072;i++){
x=x*6364136223846793005ULL+1;y=y*1442695040888963407ULL+1;
assert(a32(x)==((uint32_t)x&0x33333333u));assert(o32(x)==((uint32_t)x|0x0f0f0f0fu));assert(e32(x)==((uint32_t)x^0x55555555u));
assert(a64(x)==(x&0x00ff00ff00ff00ffULL));assert(o64(x)==(x|0x3333333333333333ULL));assert(e64(x)==(x^0x5555555555555555ULL));
assert(sparse(x)==(x&0x0123456789abcdefULL));assert(rem8(x)==((uint32_t)x%256));assert(rem16(x)==(((uint32_t)x%65536)^255));
assert(left_used(x,y)==((y|(x<<4))^(x<<4)));assert(both_used(x)==(x<<4));
}puts("1441792 logical/fusion control checks passed");}
