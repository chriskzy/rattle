// SPDX-License-Identifier: LicenseRef-MITNC-1.0

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <dlfcn.h>
#include <time.h>
static const char *names[]={"l32","r32","l64","r64","wrapped32","wrapped64"};
static uint64_t tick(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return t.tv_sec*1000000000ULL+t.tv_nsec;}
static uint64_t call(void*f,int k,uint64_t x){switch(k){case 0:case 1:case 4:return ((uint32_t(*)(uint32_t))f)(x);default:return ((uint64_t(*)(uint64_t))f)(x);}}
static uint64_t ref(int k,uint64_t x){switch(k){case 0:return (uint32_t)x<<7;case 1:return (uint32_t)x>>13;case 2:return x<<17;case 3:return x>>27;case 4:return (uint32_t)x<<5;default:return x>>35;}}
int main(int argc,char**argv){assert(argc>=5&&argc<=8);int k=atoi(argv[1]),n=argc-2;void*f[6];for(int a=0;a<n;a++){void*h=dlopen(argv[a+2],RTLD_NOW|RTLD_LOCAL);assert(h);f[a]=dlsym(h,names[k]);assert(f[a]);}uint64_t x=1;for(int i=0;i<262144;i++){x=x*6364136223846793005ULL+1;for(int a=0;a<n;a++)assert(call(f[a],k,x)==ref(k,x));}for(unsigned i=0;i<65536;i++)for(int a=0;a<n;a++)assert(call(f[a],k,i)==ref(k,i));fprintf(stderr,"%s %d checks passed\n",names[k],n*(262144+65536));for(int r=0;r<20;r++){uint64_t sum0=0;for(int j=0;j<n;j++){int a=(r+j)%n;uint64_t x=r+1,sum=0,t=tick();for(int i=0;i<1000000;i++){x=x*6364136223846793005ULL+1;uint64_t q=call(f[a],k,x);sum+=q;
#ifdef DEPENDENT
x^=q;
#endif
}uint64_t elapsed=tick()-t;if(j==0)sum0=sum;else assert(sum==sum0);if(r>=5)printf("%s,%d,%d,%llu\n",names[k],r,a,(unsigned long long)elapsed);}}}
