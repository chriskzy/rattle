// SPDX-License-Identifier: Apache-2.0

#include <assert.h>
#include <stdint.h>
#include <stdio.h>
extern uint64_t high_u(uint64_t,uint64_t);
extern uint64_t high_s(uint64_t,uint64_t);
static uint64_t rng=UINT64_C(0x8ad6e71b);
static uint64_t next(void){rng=rng*UINT64_C(6364136223846793005)+UINT64_C(1442695040888963407); return rng;}
static void check(uint64_t a,uint64_t b){
    assert(high_u(a,b)==(uint64_t)(((__uint128_t)a*b)>>64));
    __int128 product=(__int128)(int64_t)a*(__int128)(int64_t)b;
    assert(high_s(a,b)==(uint64_t)(((__uint128_t)product)>>64));
}
int main(void){
    const uint64_t edges[]={0,1,2,UINT32_MAX,UINT64_C(1)<<32,UINT64_C(1)<<63,(UINT64_C(1)<<63)-1,UINT64_MAX-1,UINT64_MAX};
    size_t n=sizeof(edges)/sizeof(edges[0]);
    for(size_t i=0;i<n;i++)for(size_t j=0;j<n;j++)check(edges[i],edges[j]);
    for(size_t i=0;i<1000000;i++){uint64_t a=next(),b=next();check(a,b);}
    printf("%zu signed/unsigned multiply-high native checks passed\n",(n*n+1000000)*2);
}
