// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <assert.h>
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <time.h>
typedef uint32_t(*fn4)(uint32_t,uint32_t,uint32_t,uint32_t);
static uint64_t tick(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return (uint64_t)t.tv_sec*1000000000ULL+t.tv_nsec;}
static uint64_t draw(uint64_t x){return x*6364136223846793005ULL+1;}
static uint32_t oracle(int mode,uint32_t x,uint32_t y,uint32_t z,uint32_t w){if(mode){return (x/3)^(y/5)^(z%13)^(w%17);}uint32_t a=(x/3)^y,b=(a/5)^z,c=(b%13)^w;return (c%17)^x;}
int main(int argc,char**argv){
 assert(argc==4);void*h[3];for(int i=0;i<3;i++){h[i]=dlopen(argv[i+1],RTLD_NOW|RTLD_LOCAL|RTLD_FIRST);assert(h[i]);}
 const char*names[]={"chain4","independent4"};uint64_t checks=0;
 for(int mode=0;mode<2;mode++){
  fn4 f[3];for(int v=0;v<3;v++){f[v]=(fn4)dlsym(h[v],names[mode]);assert(f[v]);}
  uint64_t a=1,b=2,c=3,d=4;
  for(unsigned i=0;i<262144;i++){a=draw(a);b=draw(b);c=draw(c);d=draw(d);uint32_t expected=oracle(mode,a>>16,b>>16,c>>16,d>>16);for(int v=0;v<3;v++){assert(f[v](a>>16,b>>16,c>>16,d>>16)==expected);checks++;}}
  const uint32_t edge[]={0,1,2,3,4,5,12,13,16,17,0x7fffffffU,0x80000000U,UINT32_MAX};
  for(unsigned i=0;i<13;i++)for(unsigned j=0;j<13;j++)for(unsigned k=0;k<13;k++)for(unsigned l=0;l<13;l++)for(int v=0;v<3;v++){assert(f[v](edge[i],edge[j],edge[k],edge[l])==oracle(mode,edge[i],edge[j],edge[k],edge[l]));checks++;}
  for(unsigned round=0;round<30;round++){
   uint64_t expected=0;for(unsigned j=0;j<3;j++){
    unsigned v=(round+j)%3;uint64_t a=round+1,b=round+2,c=round+3,d=round+4,acc=0,start=tick();
    for(unsigned k=0;k<500000;k++){a=draw(a);b=draw(b);c=draw(c);d=draw(d);uint32_t result=f[v](a,b,c,d);
#ifdef DEPENDENT
     a^=result;
#endif
     acc+=result;
    }
    uint64_t elapsed=tick()-start;if(j==0)expected=acc;else assert(acc==expected);if(round>=6)printf("%s,%u,%u,%llu\n",names[mode],round,v,(unsigned long long)elapsed);
   }
  }
 }
 fprintf(stderr,"composed native oracle checks: %llu\n",(unsigned long long)checks);
}
