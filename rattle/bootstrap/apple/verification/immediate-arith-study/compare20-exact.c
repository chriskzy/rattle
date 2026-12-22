// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <dlfcn.h>
#include <assert.h>
typedef uint32_t(*fn)(uint32_t);
static uint32_t oracle(uint32_t seed) {const uint64_t n=1000000;return (uint32_t)(4*((__uint128_t)n*seed+(__uint128_t)0x9e3779b9ULL*n*(n-1)/2)+(__uint128_t)n*(0x12345678ULL+0x87654321ULL+0x5fe3d2c1ULL));}
static uint64_t now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return t.tv_sec*1000000000ULL+t.tv_nsec;}
static uint32_t tiled(fn fun,uint32_t seed,unsigned chunk){uint32_t acc=0;for(unsigned i=0;i<1000000;i+=chunk){acc+=fun(seed);seed+=chunk*0x9e3779b9u;}return acc;}
int main(int argc,char**argv){assert(argc==5);void *a=dlopen(argv[1],RTLD_NOW),*b=dlopen(argv[2],RTLD_NOW),*c=dlopen(argv[3],RTLD_NOW);assert(a&&b&&c);fn fs[4]={(fn)dlsym(a,"raw_loop"),(fn)dlsym(b,"raw_loop"),(fn)dlsym(c,argv[4]),(fn)dlsym(c,"rust_raw_loop")};const char* names[4]={"rattled_base","rattled_opt","rust_matched_tile","rust_full"};for(int k=0;k<4;k++)assert(fs[k]);uint32_t seed=0;for(int i=0;i<64;i++){seed=seed*1664525+1013904223;uint32_t v=oracle(seed);for(int k=0;k<4;k++)assert((k==3?fs[k](seed):tiled(fs[k],seed,20))==v);}for(int i=0;i<60;i++){seed=seed*1664525+1013904223;uint32_t v=oracle(seed);for(int j=0;j<4;j++){int k=(i+j)%4;uint64_t st=now();uint32_t got=k==3?fs[k](seed):tiled(fs[k],seed,20);uint64_t et=now();assert(got==v);printf("%s,%d,%llu\n",names[k],i,(unsigned long long)(et-st));}}}
