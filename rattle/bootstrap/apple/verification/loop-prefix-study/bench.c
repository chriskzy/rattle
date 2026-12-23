#ifndef DELTA
#define DELTA 3000u
#endif
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
extern uint32_t raw_loop(uint32_t);
static uint64_t ns(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC_RAW,&t); return (uint64_t)t.tv_sec*1000000000ull+t.tv_nsec; }
static uint32_t next(uint32_t x) { return x*1664525u+1013904223u; }
int main(int argc,char**argv) {
    uint32_t x=5; uint64_t sum=0; const uint32_t count=argc>1?strtoul(argv[1],0,10):2000000;
    const uint32_t edge[] = {0,1,UINT32_MAX,UINT32_MAX-DELTA+1u,UINT32_MAX-DELTA,0x80000000};
    for(int i=0;i<6;i++) if(raw_loop(edge[i])!=edge[i]+DELTA) return 1;
    for(int i=0;i<65536;i++){ x=next(x); if(raw_loop(x)!=x+DELTA) return 2; }
    uint64_t t=ns();
    for(uint32_t i=0;i<count;i++) { x=next(x); sum+=raw_loop(x); }
    printf("%.3f %" PRIu64 "\n", (double)(ns()-t)/count,sum);
    return 0;
}
