// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <assert.h>
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <time.h>

typedef uint32_t (*fn32)(uint32_t);
typedef uint32_t (*fn2)(uint32_t,uint32_t);
typedef int32_t (*fni)(int32_t);
static uint64_t tick(void) {
  struct timespec t; clock_gettime(CLOCK_MONOTONIC_RAW,&t);
  return (uint64_t)t.tv_sec*1000000000ULL+t.tv_nsec;
}
static uint64_t draw(uint64_t x) { return x*6364136223846793005ULL+1; }
static uint32_t oracle(uint32_t x,uint32_t d,int is_rem) { return is_rem ? x%d : x/d; }
static void checked(fn32 f[3],uint32_t d,int rem,uint32_t x,uint64_t *n) {
  uint32_t expected=oracle(x,d,rem);
  for(int v=0;v<3;v++){assert(f[v](x)==expected);++*n;}
}
int main(int argc,char **argv){
  assert(argc==4);
  void *h[3];for(int v=0;v<3;v++){h[v]=dlopen(argv[v+1],RTLD_NOW|RTLD_LOCAL|RTLD_FIRST); assert(h[v]);}
  const uint32_t divisors[]={3,5,9,10,12,13,17,255,257,1000,65535,7};
  uint64_t checks=0;
  for(int v=0;v<3;v++){
    fn2 reuse=(fn2)dlsym(h[v],"reuse"), branch=(fn2)dlsym(h[v],"branch");
    fni signed_div=(fni)dlsym(h[v],"div_signed");assert(reuse&&branch&&signed_div);
    uint64_t x=42,y=1337;
    for(unsigned k=0;k<65536;k++){
      x=draw(x);y=draw(y);uint32_t a=(uint32_t)(x>>16),b=(uint32_t)(y>>16);
      assert(reuse(a,b)==((a/3)^(a%5)^b));
      assert(branch(a,b)==(a<b?a/5:a%13));
      assert(signed_div((int32_t)a)==((int32_t)a)/3);checks+=3;
    }
  }
  for(unsigned d_idx=0;d_idx<sizeof(divisors)/sizeof(divisors[0]);d_idx++){
    uint32_t d=divisors[d_idx];
    for(int rem=0;rem<2;rem++){
      char name[30];snprintf(name,sizeof name,"%s_%u",rem?"rem":"div",d);
      fn32 f[3];for(int v=0;v<3;v++){f[v]=(fn32)dlsym(h[v],name);assert(f[v]);}
      uint64_t x=1;
      for(unsigned i=0;i<131072;i++){
        x=draw(x);checked(f,d,rem,(uint32_t)(x>>16),&checks);
        // Samples around exact quotient transitions, including near UINT_MAX.
        uint32_t q=(uint32_t)(x>>32)%(UINT32_MAX/d+1u);
        uint32_t center=q*d;
        checked(f,d,rem,center,&checks);
        if(center>0)checked(f,d,rem,center-1,&checks);
        if(center<UINT32_MAX)checked(f,d,rem,center+1,&checks);
      }
      for(unsigned i=0;i<32;i++){
        uint32_t v=1u<<i;checked(f,d,rem,v-1,&checks);checked(f,d,rem,v,&checks);checked(f,d,rem,v+1,&checks);
      }
      checked(f,d,rem,UINT32_MAX,&checks);
      for(unsigned round=0;round<30;round++){
        uint64_t expected=0;
        for(unsigned j=0;j<3;j++){
          unsigned m=(round+j)%3;uint64_t acc=0,x=round+1,t=tick();
          for(unsigned i=0;i<500000;i++){
            x=draw(x);
#ifdef DEPENDENT
            x^=f[m]((uint32_t)x);acc+=x;
#else
            acc+=f[m]((uint32_t)x);
#endif
          }
          uint64_t elapsed=tick()-t;if(j==0)expected=acc;else assert(acc==expected);
          if(round>=6)printf("%s,%u,%u,%llu\n",name,round,m,(unsigned long long)elapsed);
        }
      }
    }
  }
  fprintf(stderr,"native oracle checks: %llu\n",(unsigned long long)checks);
}
