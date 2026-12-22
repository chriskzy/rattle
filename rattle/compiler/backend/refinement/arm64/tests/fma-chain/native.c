// SPDX-License-Identifier: Apache-2.0
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <string.h>
#include <time.h>
#include <math.h>
typedef float(*sf)(float,float,float,float,float,float*);
typedef double(*df)(double,double,double,double,double,double*);
extern float baseline_s(float,float,float,float,float,float*),resident_s(float,float,float,float,float,float*),rust_chain_s(float,float,float,float,float,float*);
extern double baseline_d(double,double,double,double,double,double*),resident_d(double,double,double,double,double,double*),rust_chain_d(double,double,double,double,double,double*);
static sf const single[]={baseline_s,resident_s,rust_chain_s};
static df const dbl[]={baseline_d,resident_d,rust_chain_d};
static uint64_t fpsr(void){uint64_t x;asm volatile("mrs %0,fpsr":"=r"(x));return x;}
static uint64_t fpcr(void){uint64_t x;asm volatile("mrs %0,fpcr":"=r"(x));return x;}
static void set_fpsr(uint64_t x){asm volatile("msr fpsr,%0"::"r"(x):"memory");}
static void set_fpcr(uint64_t x){asm volatile("msr fpcr,%0"::"r"(x):"memory");}
typedef struct {uint64_t w,a,b,c,d,e,t,u,flags;} sample;
static float f32(uint64_t b){uint32_t v=(uint32_t)b;float x;memcpy(&x,&v,4);return x;}
static double f64(uint64_t v){double x;memcpy(&x,&v,8);return x;}
static uint64_t bits32(float x){uint32_t v;memcpy(&v,&x,4);return v;}
static uint64_t bits64(double x){uint64_t v;memcpy(&v,&x,8);return v;}
static void verify(const char*path){
 FILE*f=fopen(path,"rb");assert(f);unsigned n=0;sample s;
 while(fread(&s,sizeof s,1,f)==1){
  uint64_t seed=n%32, wantstatus=seed|s.flags;
  for(unsigned k=0;k<3;k++){
   uint64_t t,u,ret,status;
   if(s.w==32){
    struct {uint32_t pre;float out[2];uint32_t post;} a={0xfa13beef,{0,0},0x42dead19};
    set_fpsr(seed);
    float r=single[k](f32(s.a),f32(s.b),f32(s.c),f32(s.d),f32(s.e),a.out);
    status=fpsr();t=bits32(a.out[0]);u=bits32(a.out[1]);ret=bits32(r);assert(a.pre==0xfa13beef && a.post==0x42dead19);
   }else{
    struct {uint64_t pre;double out[2];uint64_t post;} a={0xfa13beef,{0,0},0x42dead19};
    set_fpsr(seed);
    double r=dbl[k](f64(s.a),f64(s.b),f64(s.c),f64(s.d),f64(s.e),a.out);
    status=fpsr();t=bits64(a.out[0]);u=bits64(a.out[1]);ret=bits64(r);assert(a.pre==0xfa13beef && a.post==0x42dead19);
   }
   if(t!=s.t||u!=s.u||ret!=s.u||status!=wantstatus){
    fprintf(stderr,"width %llu variant %u input %016llx/%016llx/%016llx/%016llx/%016llx actual %016llx/%016llx/%016llx/%llx expected %016llx/%016llx/%llx\n",s.w,k,s.a,s.b,s.c,s.d,s.e,t,u,ret,status,s.t,s.u,wantstatus);exit(1);
   }
  }n++;
 }
 assert(feof(f));fclose(f);printf("%u input chains, %u exact comparisons (two stored results, return, sticky FPSR and canaries).\n",n,n*3);
}
static uint64_t now(void){return clock_gettime_nsec_np(CLOCK_UPTIME_RAW);}
static volatile uint64_t sink;
__attribute__((noinline)) static uint64_t bench_s(sf fn,unsigned n){
 float out[2],x=0.25f;uint64_t start=now();
 for(unsigned i=0;i<n;i++)x=fn(x,0.875f,0.03125f,0.5f,0.125f,out);
 uint64_t time=now()-start;sink^=bits32(x)^bits32(out[0]);return time;
}
__attribute__((noinline)) static uint64_t bench_d(df fn,unsigned n){
 double out[2],x=0.25;uint64_t start=now();
 for(unsigned i=0;i<n;i++)x=fn(x,0.875,0.03125,0.5,0.125,out);
 uint64_t time=now()-start;sink^=bits64(x)^bits64(out[0]);return time;
}
int main(int argc,char**argv){
 assert(argc==2);uint64_t cr=fpcr(),sr=fpsr();set_fpcr(0);
 verify(argv[1]);
 unsigned n=2000000;
 for(unsigned i=0;i<3;i++){bench_s(single[i],10000);bench_d(dbl[i],10000);}
 for(unsigned r=0;r<15;r++)for(unsigned j=0;j<3;j++){
  unsigned k=(r+j)%3;printf("bench,s,%u,%u,%.6f\n",r,k,(double)bench_s(single[k],n)/n);
  printf("bench,d,%u,%u,%.6f\n",r,k,(double)bench_d(dbl[k],n)/n);
 }
 set_fpcr(cr);set_fpsr(sr);return 0;
}
