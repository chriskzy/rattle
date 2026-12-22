// SPDX-License-Identifier: Apache-2.0
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#include <time.h>
#include <inttypes.h>
#include <assert.h>

extern void rattle_scalar(const uint16_t*,uint32_t*);
extern void rattle_vector(const uint16_t*,uint32_t*);
extern void rust_vector(const uint16_t*,uint32_t*);
extern uint32_t rust_bits(uint16_t);
#ifdef WITH_SOURCE
extern uint32_t rattle_f16_to_f32_bits(uint16_t);
#endif

static uint64_t fpsr(void){uint64_t v;asm volatile("mrs %0,fpsr":"=r"(v));return v;}
static uint64_t fpcr(void){uint64_t v;asm volatile("mrs %0,fpcr":"=r"(v));return v;}
static void set_fpsr(uint64_t v){asm volatile("msr fpsr,%0"::"r"(v):"memory");}
static void set_fpcr(uint64_t v){asm volatile("msr fpcr,%0"::"r"(v):"memory");}
static int signal_nan(uint16_t u){return ((u & 0x7c00)==0x7c00) && ((u & 0x3ff)>0) && !(u & 0x200);}
static uint32_t reference(uint16_t u) {
    unsigned e=(u/1024u)%32u, f=u%1024u;
    if(e==31 && f) return ((uint32_t)(u & 0x8000)<<16)|0x7fc00000u|(f*8192u);
    float mag=e==31?INFINITY:e==0?ldexpf((float)f,-24):ldexpf((float)(1024+f),(int)e-25);
    float y=copysignf(mag,u&0x8000?-1.0f:1.0f);
    uint32_t result;memcpy(&result,&y,4);return result;
}
static uint16_t inputs[65536];
static uint32_t outputs[65536];
static uint32_t expected[65536];
static volatile uint64_t sink;
static uint64_t now(void){return clock_gettime_nsec_np(CLOCK_UPTIME_RAW);}
static void scalar(void){for(unsigned i=0;i<65536;++i) rattle_scalar(inputs+i,outputs+i);}
static void vector(void){for(unsigned i=0;i<65536;i+=8) rattle_vector(inputs+i,outputs+i);}
static void rustv(void){for(unsigned i=0;i<65536;i+=8) rust_vector(inputs+i,outputs+i);}
static void rustb(void){for(unsigned i=0;i<65536;++i) outputs[i]=rust_bits(inputs[i]);}
#ifdef WITH_SOURCE
static void source(void){for(unsigned i=0;i<65536;++i) outputs[i]=rattle_f16_to_f32_bits(inputs[i]);}
#endif
int main(void){
    uint64_t oldcr=fpcr(),oldsr=fpsr();
    set_fpcr(0);
    unsigned checks=0;
    for(unsigned u=0;u<65536;++u){
        uint16_t bits=(uint16_t)u;
        uint32_t want=reference(bits),got=0;
        uint64_t seed=(u&1)?16:0;
        set_fpsr(seed);rattle_scalar(&bits,&got);
        assert(got==want && fpsr()==(seed|(uint64_t)signal_nan(bits)));++checks;
        assert(rust_bits(bits)==want);++checks;
#ifdef WITH_SOURCE
        assert(rattle_f16_to_f32_bits(bits)==want);++checks;
#endif
        for(unsigned lane=0;lane<8;++lane){
            uint16_t in[8]={0,0x8000,0x7c00,0x7e00,0x0001,0x8001,0x3c00,0x7bff};
            uint32_t out[8],want8[8];
            in[lane]=bits;
            for(unsigned j=0;j<8;++j)want8[j]=reference(in[j]);
            set_fpsr(seed);rattle_vector(in,out);
            assert(fpsr()==(seed|(uint64_t)signal_nan(bits)));
            for(unsigned j=0;j<8;++j){assert(out[j]==want8[j]);++checks;}
            set_fpsr(seed);rust_vector(in,out);
            assert(fpsr()==(seed|(uint64_t)signal_nan(bits)));
            for(unsigned j=0;j<8;++j){assert(out[j]==want8[j]);++checks;}
        }
        /* Distinct permuted full FP16 domain, including all special values. */
        inputs[u]=(uint16_t)(u*40503u+17u);expected[u]=reference(inputs[u]);
    }
    printf("All %u value comparisons passed, plus each native call's sticky FPSR.\n",checks);
    /* Default-NaN differs and must not enter the proof domain. */
    set_fpcr(1ull<<25);uint16_t payload=0xfe01;uint32_t got=0;
    set_fpsr(0);rattle_scalar(&payload,&got);assert(got==0x7fc00000);set_fpcr(0);
    void(*fn[])(void)={
#ifdef WITH_SOURCE
      source,
#endif
      scalar,vector,rustb,rustv};
    const char* name[]={
#ifdef WITH_SOURCE
      "historical_verified_source_split",
#endif
      "native_scalar","native_vector","rust_bits","rust_vector"};
    unsigned count=sizeof fn/sizeof fn[0];
    for(unsigned i=0;i<count;i++)fn[i]();
    puts("variant,round,ns_per_value");
    for(unsigned r=0;r<15;++r)for(unsigned i=0;i<count;++i){
        unsigned id=(r+i)%count; uint64_t a=now();
        for(unsigned j=0;j<64;++j){fn[id](); sink+=outputs[(r*7651+j*1013)%65536];}
        uint64_t dt=now()-a;
        assert(memcmp(outputs,expected,sizeof outputs)==0);
        printf("%s,%u,%.6f\n",name[id],r,(double)dt/(65536*64));
    }
    set_fpcr(oldcr);set_fpsr(oldsr);return 0;
}
