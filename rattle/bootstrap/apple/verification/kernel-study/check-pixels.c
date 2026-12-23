/* SPDX-License-Identifier: Apache-2.0 */
#include <stdint.h>
#include <stdio.h>
extern uint64_t box2x2(uint64_t a, uint64_t b),box2x2_compact(uint64_t,uint64_t);

static uint64_t next(uint64_t x) {
    x ^= x << 13; x ^= x >> 7; return x ^ (x << 17);
}
int main(void) {
    uint64_t a=0, b=0, rng=7;
    for (int n=0;n<100002;n++) {
        if(n==1) a=b=UINT64_MAX;
        if(n>1) { a=rng=next(rng); b=rng=next(rng); }
        uint64_t want=0;
        for(unsigned i=0;i<4;i++) {
            unsigned s=i*16;
            uint64_t sum=((a>>s)&255)+((a>>(s+8))&255)+((b>>s)&255)+((b>>(s+8))&255);
            want|=((sum+2)/4)<<(8*i);
        }
        if(box2x2(a,b)!=want || box2x2_compact(a,b)!=want) { fprintf(stderr,"Mismatch at pair %d\n",n); return 1; }
    }
    puts("100002 packed row pairs match the scalar oracle");
}
