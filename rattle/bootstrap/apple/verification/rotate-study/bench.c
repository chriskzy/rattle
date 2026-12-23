// SPDX-License-Identifier: LicenseRef-MITNC-1.0

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <dlfcn.h>
#include <time.h>
static const char *names[]={"rr32","rl32","rr64","rl64","rr8","rl16"};
static uint64_t tick(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return t.tv_sec*1000000000ULL+t.tv_nsec;}
static uint64_t call(void*f,int k,uint64_t x){switch(k){case 0:case 1:return ((uint32_t(*)(uint32_t))f)(x);case 2:case 3:return ((uint64_t(*)(uint64_t))f)(x);case 4:return ((uint8_t(*)(uint8_t))f)(x);default:return ((uint16_t(*)(uint16_t))f)(x);}}
static uint64_t ref(int k,uint64_t x){const unsigned widths[]={32,32,64,64,8,16},r[]={7,19,17,37,3,11};unsigned w=widths[k],s=r[k];uint64_t mask=w==64?~0ULL:((1ULL<<w)-1);x&=mask;return ((x>>s)|(x<<(w-s)))&mask;}
int main(int argc,char**argv){assert(argc>=5&&argc<=8);int k=atoi(argv[1]),n=argc-2;void*f[6];for(int a=0;a<n;a++){void*h=dlopen(argv[a+2],RTLD_NOW|RTLD_LOCAL);assert(h);f[a]=dlsym(h,names[k]);assert(f[a]);}uint64_t x=1;for(int i=0;i<262144;i++){x=x*6364136223846793005ULL+1;for(int a=0;a<n;a++)assert(call(f[a],k,x)==ref(k,x));}for(unsigned i=0;i<65536;i++)for(int a=0;a<n;a++)assert(call(f[a],k,i)==ref(k,i));fprintf(stderr,"%s %d checks passed\n",names[k],n*(262144+65536));for(int r=0;r<40;r++){uint64_t sum0=0;for(int j=0;j<n;j++){int a=(r+j)%n;uint64_t x=r+1,sum=0,t=tick();for(int i=0;i<1000000;i++){x=x*6364136223846793005ULL+1;uint64_t q=call(f[a],k,x);sum+=q;
#ifdef DEPENDENT
x^=q;
#endif
}uint64_t elapsed=tick()-t;if(j==0)sum0=sum;else assert(sum==sum0);if(r>=10)printf("%s,%d,%d,%llu\n",names[k],r,a,(unsigned long long)elapsed);}}}
