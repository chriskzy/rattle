// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <dlfcn.h>
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#define N 1000000u
#define CHECK_N 200000u
#ifndef ARMS
#define ARMS 4
#endif
#define ROUNDS 36
static uint64_t seed=0x1234fedcba987654ULL;
static uint64_t next(void) {seed^=seed>>12;seed^=seed<<25;seed^=seed>>27;return seed*0x2545F4914F6CDD1DULL;}
static uint64_t ns(clockid_t id){ struct timespec t; if(clock_gettime(id,&t))abort(); return (uint64_t)t.tv_sec*1000000000ull+(uint64_t)t.tv_nsec; }
typedef uint32_t (*dot32)(uint32_t,uint32_t,uint32_t,uint32_t,uint32_t,uint32_t,uint32_t,uint32_t);
typedef uint64_t (*dot64)(uint64_t,uint64_t,uint64_t,uint64_t,uint64_t,uint64_t,uint64_t,uint64_t);
static uint64_t cases[CHECK_N][8];
static void *lookup(void *h,const char *name){void *p=dlsym(h,name);if(!p){fprintf(stderr,"%s\n",dlerror());exit(2);}return p;}
static volatile uint64_t sink;
static uint64_t run32(dot32 f,unsigned dep){uint32_t a=1,b=2,c=3,d=4;for(uint32_t i=0;i<N/4;++i){uint32_t v=0x9e3779b9u*i; if(dep){a=f(a,v,7,13,17,23,29,31); a=f(a,v+1,7,13,17,23,29,31);a=f(a,v+2,7,13,17,23,29,31);a=f(a,v+3,7,13,17,23,29,31);}else{a+=f(v,3,7,13,17,23,29,31);b+=f(v+1,3,7,13,17,23,29,31);c+=f(v+2,3,7,13,17,23,29,31);d+=f(v+3,3,7,13,17,23,29,31);}}return a+b+c+d;}
static uint64_t run64(dot64 f,unsigned dep){uint64_t a=1,b=2,c=3,d=4;for(uint32_t i=0;i<N/4;++i){uint64_t v=0x9e3779b97f4a7c15ull*i; if(dep){a=f(a,v,7,13,17,23,29,31); a=f(a,v+1,7,13,17,23,29,31);a=f(a,v+2,7,13,17,23,29,31);a=f(a,v+3,7,13,17,23,29,31);}else{a+=f(v,3,7,13,17,23,29,31);b+=f(v+1,3,7,13,17,23,29,31);c+=f(v+2,3,7,13,17,23,29,31);d+=f(v+3,3,7,13,17,23,29,31);}}return a+b+c+d;}
int main(int argc,char **argv){if(argc!=1+ARMS)return 2; const char* ss=getenv("DOT_SEED"); if(ss)seed=strtoull(ss,0,0); if(!seed)return 2;dot32 f32[ARMS];dot64 f64[ARMS]; for(unsigned i=0;i<ARMS;++i){void*h=dlopen(argv[i+1],RTLD_NOW|RTLD_LOCAL);if(!h){fprintf(stderr,"%s\n",dlerror());return 2;}f32[i]=(dot32)lookup(h,"dot32");f64[i]=(dot64)lookup(h,"dot64");}
const uint64_t e[]={0,1,UINT64_MAX,1ull<<63,(1ull<<63)-1,1ull<<32,UINT32_MAX,1ull<<31,127,128,255};
for(unsigned i=0;i<CHECK_N;++i)for(unsigned k=0;k<8;k++)cases[i][k]=i<14641?e[((i/(k==0||k==4?1:k==1||k==5?11:k==2||k==6?121:1331))+k)%11]:next();
for(unsigned i=0;i<CHECK_N;++i){const uint64_t*r=cases[i];uint32_t r32=(uint32_t)r[0]*(uint32_t)r[1]+(uint32_t)r[2]*(uint32_t)r[3]+(uint32_t)r[4]*(uint32_t)r[5]+(uint32_t)r[6]*(uint32_t)r[7];uint64_t r64=r[0]*r[1]+r[2]*r[3]+r[4]*r[5]+r[6]*r[7];for(unsigned j=0;j<ARMS;j++){if(r32!=f32[j](r[0],r[1],r[2],r[3],r[4],r[5],r[6],r[7])||r64!=f64[j](r[0],r[1],r[2],r[3],r[4],r[5],r[6],r[7])){fprintf(stderr,"Mismatch %u %u\n",i,j);return 1;}}}
fprintf(stderr,"%u exact oracle checks per arm\n",2*CHECK_N);printf("round,arm,width,dependent,cpu_ns,wall_ns\n");for(unsigned w=0;w<2;w++)for(unsigned dep=0;dep<2;dep++){uint64_t expected=w?run64(f64[0],dep):run32(f32[0],dep);for(unsigned r=0;r<ROUNDS;r++){unsigned order[ARMS];for(unsigned k=0;k<ARMS;k++)order[k]=k;for(unsigned k=ARMS-1;k;k--){unsigned j=next()%(k+1),t=order[k];order[k]=order[j];order[j]=t;}for(unsigned j=0;j<ARMS;j++){unsigned a=order[j];uint64_t wall=ns(CLOCK_MONOTONIC_RAW),cpu=ns(CLOCK_THREAD_CPUTIME_ID);uint64_t got=w?run64(f64[a],dep):run32(f32[a],dep);uint64_t c=ns(CLOCK_THREAD_CPUTIME_ID)-cpu,n=ns(CLOCK_MONOTONIC_RAW)-wall;if(got!=expected)abort();sink=got;printf("%u,%u,%u,%u,%"PRIu64",%"PRIu64"\n",r,a,w?64:32,dep,c,n);}}}return 0;}
