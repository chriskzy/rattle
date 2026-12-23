/* SPDX-License-Identifier: LicenseRef-MITNC-1.0 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <dlfcn.h>
#include <time.h>
typedef uint32_t(*Kernel)(uint32_t);
static uint64_t tick(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return t.tv_sec*1000000000ULL+t.tv_nsec;}
static uint32_t ref(uint32_t x){uint32_t v=0;for(unsigned i=0;i<32;i++)v^=x>>i;return v;}
int main(int argc,char**argv){assert(argc==5);Kernel k[7];void *p=dlopen(argv[1],RTLD_NOW|RTLD_LOCAL),*q=dlopen(argv[2],RTLD_NOW|RTLD_LOCAL),*s=dlopen(argv[3],RTLD_NOW|RTLD_LOCAL),*r=dlopen(argv[4],RTLD_NOW|RTLD_LOCAL);assert(p&&q&&r&&s);k[0]=(Kernel)dlsym(p,"gray");k[1]=(Kernel)dlsym(q,"gray");k[2]=(Kernel)dlsym(s,"gray");k[3]=(Kernel)dlsym(r,"gray_loop");k[4]=(Kernel)dlsym(r,"gray_fixed");k[5]=(Kernel)dlsym(r,"gray_fast");k[6]=(Kernel)dlsym(r,"gray_pmull");
for(int v=0;v<7;v++)assert(k[v]);uint64_t x=1;
for(unsigned i=0;i<524288;i++){x=x*6364136223846793005ULL+1;uint32_t a=x;uint32_t z=ref(a);for(unsigned j=0;j<7;j++)assert(k[j](a)==z);}
for(unsigned i=0;i<32;i++){uint32_t a=1u<<i;for(unsigned j=0;j<7;j++){assert(k[j](a)==ref(a));assert(k[j](~a)==ref(~a));assert(k[j](a-1)==ref(a-1));}}
fprintf(stderr,"%u checks passed\n",7*(524288+96));
for(int round=0;round<36;round++){uint64_t expected=0;for(int j=0;j<7;j++){int a=(round+j)%7;uint64_t state=round+1,sum=0,t=tick();for(unsigned i=0;i<1000000;i++){state=state*6364136223846793005ULL+1;uint32_t z=k[a]((uint32_t)state);sum+=z;
#ifdef DEPENDENT
state ^= z;
#endif
}uint64_t elapsed=tick()-t;if(j==0)expected=sum;else assert(sum==expected);if(round>=6)printf("%d,%d,%llu\n",round,a,(unsigned long long)elapsed);}}
}
