// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <string.h>
#include <time.h>
typedef void(*frame_fn)(uint8_t*);
extern void baseline_s(uint8_t*),resident_s(uint8_t*),compact_s(uint8_t*),rust_frame_s(uint8_t*);
extern void baseline_d(uint8_t*),resident_d(uint8_t*),compact_d(uint8_t*),rust_frame_d(uint8_t*);
static frame_fn const single[]={baseline_s,resident_s,compact_s,rust_frame_s};
static frame_fn const dbl[]={baseline_d,resident_d,compact_d,rust_frame_d};
static uint64_t fpsr(void){uint64_t x;asm volatile("mrs %0,fpsr":"=r"(x));return x;}
static uint64_t fpcr(void){uint64_t x;asm volatile("mrs %0,fpcr":"=r"(x));return x;}
static void set_fpsr(uint64_t x){asm volatile("msr fpsr,%0"::"r"(x):"memory");}
static void set_fpcr(uint64_t x){asm volatile("msr fpcr,%0"::"r"(x):"memory");}
typedef struct {uint64_t w,a,b,c,d,e,t,u,flags;} sample;
static void put(uint8_t* p,unsigned n,uint64_t x){memcpy(p,&x,n);}
static uint64_t get(const uint8_t* p,unsigned n){uint64_t x=0;memcpy(&x,p,n);return x;}
static void verify(const char*path){
 FILE*f=fopen(path,"rb");assert(f);unsigned count=0;sample s;
 while(fread(&s,sizeof s,1,f)==1){
  unsigned n=(unsigned)s.w/8;
  _Alignas(16) uint8_t input[80],expected[80],actual[80];
  memset(input,0xa5,sizeof input);uint8_t*p=input+8;
  put(p+56,n,s.a);put(p+48,n,s.b);put(p+40,n,s.c);put(p+24,n,s.d);put(p+16,n,s.e);
  memcpy(expected,input,sizeof input);put(expected+8+32,n,s.t);put(expected+8+8,n,s.u);
  for(unsigned k=0;k<4;k++){
   memcpy(actual,input,sizeof actual);uint64_t seed=count%32;set_fpsr(seed);
   (s.w==32?single[k]:dbl[k])(actual+8);uint64_t status=fpsr();
   if(memcmp(actual,expected,sizeof actual)||status!=(seed|s.flags)){
    fprintf(stderr,"width=%llu variant=%u case=%u expected=%llx,%llx/%llx actual=%llx,%llx/%llx\n",s.w,k,count,s.t,s.u,seed|s.flags,get(actual+40,n),get(actual+16,n),status);exit(1);
   }
  }count++;
 }
 assert(feof(f));fclose(f);printf("%u frame input cases; %u exact full-memory+FPSR comparisons.\n",count,count*4);
}
static uint64_t now(void){return clock_gettime_nsec_np(CLOCK_UPTIME_RAW);}
static volatile uint64_t sink;
__attribute__((noinline)) static uint64_t bench(frame_fn fn,unsigned n,unsigned width,int dep){
 _Alignas(16) uint8_t mem[64]={0};
 if(width==32){float a=0.25f,b=0.875f,c=0.03125f,d=0.5f,e=0.125f;memcpy(mem+56,&a,4);memcpy(mem+48,&b,4);memcpy(mem+40,&c,4);memcpy(mem+24,&d,4);memcpy(mem+16,&e,4);}
 else{double a=0.25,b=0.875,c=0.03125,d=0.5,e=0.125;memcpy(mem+56,&a,8);memcpy(mem+48,&b,8);memcpy(mem+40,&c,8);memcpy(mem+24,&d,8);memcpy(mem+16,&e,8);}
 uint64_t start=now();
 for(unsigned i=0;i<n;i++){fn(mem);if(dep)put(mem+56,width/8,get(mem+8,width/8));}
 uint64_t time=now()-start;sink^=get(mem+8,width/8)^get(mem+32,width/8);return time;
}
int main(int argc,char**argv){
 assert(argc==2);uint64_t cr=fpcr(),sr=fpsr();set_fpcr(0);verify(argv[1]);
 unsigned n=2000000;
 for(unsigned k=0;k<4;k++)for(int dep=0;dep<2;dep++){bench(single[k],10000,32,dep);bench(dbl[k],10000,64,dep);}
 for(unsigned r=0;r<15;r++)for(unsigned j=0;j<4;j++)for(int dep=0;dep<2;dep++){
  unsigned k=(r+j)%4;
  printf("bench,s,%u,%u,%d,%.6f\n",r,k,dep,(double)bench(single[k],n,32,dep)/n);
  printf("bench,d,%u,%u,%d,%.6f\n",r,k,dep,(double)bench(dbl[k],n,64,dep)/n);
 }
 set_fpcr(cr);set_fpsr(sr);return 0;
}
