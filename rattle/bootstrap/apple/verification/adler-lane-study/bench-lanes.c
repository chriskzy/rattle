#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <dlfcn.h>
#include <time.h>
typedef uint32_t(*K)(uint32_t,uint32_t,uint32_t,uint32_t);
static uint64_t tick(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return t.tv_sec*1000000000ULL+t.tv_nsec;}
static uint32_t ref(uint32_t s,uint32_t a,uint32_t b,uint32_t n){while(n--){s=s*1664525u+1013904223u;a+=s>>24;b+=a;}return b;}
int main(int argc,char**argv){assert(argc>=3);K k[20];int N=argc-1;for(int i=0;i<N;i++){char *name=argv[i+1];char *sep=__builtin_strchr(name,':');*sep=0;void *h=dlopen(name,RTLD_NOW|RTLD_LOCAL);assert(h);k[i]=(K)dlsym(h,sep+1);assert(k[i]);}
uint64_t x=7,checks=0;for(unsigned i=0;i<100000;i++){x=x*6364136223846793005ULL+1;uint32_t s=x,a=x>>32,b=~s,n=i%257,expect=ref(s,a,b,n);for(int j=0;j<N;j++){assert(k[j](s,a,b,n)==expect);checks++;}}
uint32_t values[]={0,1,0xffffffffu,0x80000000u,65521u};uint32_t counts[]={0,1,2,3,4,7,8,15,16,17,255,256,5552,5553,65535};
for(unsigned i=0;i<5;i++)for(unsigned a=0;a<5;a++)for(unsigned b=0;b<5;b++)for(unsigned n=0;n<15;n++){uint32_t expect=ref(values[i],values[a],values[b],counts[n]);for(int j=0;j<N;j++){assert(k[j](values[i],values[a],values[b],counts[n])==expect);checks++;}}
fprintf(stderr,"%llu checks passed\n",(unsigned long long)checks);
uint32_t test[]={0,1,16,256,5552,65535};for(unsigned t=0;t<6;t++){uint32_t len=test[t];unsigned calls=len>=65535?100:len>=256?2000:100000;for(unsigned r=0;r<16;r++){uint64_t expected=0;for(int j=0;j<N;j++){unsigned m=(r+j)%N;uint64_t s=r+17,sum=0,start=tick();for(unsigned i=0;i<calls;i++){s=s*6364136223846793005ULL+1;sum+=k[m](s,s>>32,~(uint32_t)s,len);}
uint64_t elapsed=tick()-start;if(j==0)expected=sum;else assert(sum==expected);if(r>=4)printf("%u,%u,%u,%u,%llu\n",len,r,m,calls,(unsigned long long)elapsed);}}}}
