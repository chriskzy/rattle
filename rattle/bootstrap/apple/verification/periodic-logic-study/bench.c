// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <dlfcn.h>
#include <time.h>
typedef uint32_t(*Kernel)(uint32_t,uint32_t);
static uint64_t tick(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return t.tv_sec*1000000000ULL+t.tv_nsec;}
static uint32_t ref(uint32_t a,uint32_t b){uint32_t r=0;for(unsigned k=0;k<16;k++){r|=((a>>k)&1u)<<(2*k);r|=((b>>k)&1u)<<(2*k+1);}return r;}
int main(int argc,char**argv){assert(argc>=3&&argc<=9);int count=argc-1;Kernel k[8];
for(int i=0;i<count;i++){void*h=dlopen(argv[i+1],RTLD_NOW|RTLD_LOCAL);assert(h);k[i]=(Kernel)dlsym(h,"morton");assert(k[i]);}
uint64_t x=1;for(unsigned i=0;i<262144;i++){x=x*6364136223846793005ULL+1;uint32_t a=x,b=x>>32;uint32_t r=ref(a,b);for(int j=0;j<count;j++)assert(k[j](a,b)==r);}
for(unsigned i=0;i<65536;i++){uint32_t a=i,b=65535-i;for(int j=0;j<count;j++){assert(k[j](a,0)==ref(a,0));assert(k[j](0,b)==ref(0,b));assert(k[j](a,b)==ref(a,b));}}
fprintf(stderr,"%d checks passed\n",count*(262144+3*65536));
for(int r=0;r<40;r++){uint64_t expected=0;for(int j=0;j<count;j++){int a=(r+j)%count;uint64_t state=r+1,sum=0,t=tick();for(unsigned i=0;i<1000000;i++){state=state*6364136223846793005ULL+1;uint32_t q=k[a](state,state>>32);sum+=q;
#ifdef DEPENDENT
state ^= q;
#endif
}uint64_t elapsed=tick()-t;if(j==0)expected=sum;else assert(sum==expected);if(r>=10)printf("%d,%d,%llu\n",r,a,(unsigned long long)elapsed);}}
}
