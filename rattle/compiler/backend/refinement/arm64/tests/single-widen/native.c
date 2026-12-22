// SPDX-License-Identifier: Apache-2.0
#include <stdint.h>
#include <stdio.h>
#include <assert.h>
#include <string.h>

extern double rattle_widen(float);
extern double rust_widen(float);
static uint64_t fpsr(void){uint64_t x;asm volatile("mrs %0,fpsr":"=r"(x));return x;}
static uint64_t fpcr(void){uint64_t x;asm volatile("mrs %0,fpcr":"=r"(x));return x;}
static void set_fpsr(uint64_t x){asm volatile("msr fpsr,%0"::"r"(x):"memory");}
static void set_fpcr(uint64_t x){asm volatile("msr fpcr,%0"::"r"(x):"memory");}
static uint64_t ref(uint32_t b){
    uint64_t sign=(uint64_t)(b&0x80000000u)<<32;
    uint32_t e=(b>>23)&255, f=b&0x7fffff;
    if(e==255)return sign|0x7ff0000000000000ull|(uint64_t)f<<29|(f?0x8000000000000ull:0);
    if(e)return sign|((uint64_t)(e+896)<<52)|((uint64_t)f<<29);
    if(!f)return sign;
    unsigned m=31-__builtin_clz(f);
    return sign|((uint64_t)(m+874)<<52)|((uint64_t)(f^(1u<<m))<<(52-m));
}
static uint64_t snan(uint32_t b){return ((b&0x7f800000)==0x7f800000)&&((b&0x7fffff)>0)&&!(b&0x400000);}
static unsigned checks;
static void test(uint32_t u){
    float x;memcpy(&x,&u,4);uint64_t want=ref(u),got,seed=(u&1)?16:0;
    set_fpsr(seed);double d=rattle_widen(x);memcpy(&got,&d,8);
    assert(got==want && fpsr()==(seed|snan(u)));++checks;
    set_fpsr(seed);d=rust_widen(x);memcpy(&got,&d,8);
    assert(got==want && fpsr()==(seed|snan(u)));++checks;
}
int main(void){
    uint64_t oldcr=fpcr(),oldsr=fpsr();set_fpcr(0);
    uint32_t x=0x32715467;
    for(unsigned i=0;i<262144;i++){
        test(x);test(x&0x807fffff);test((x&0x807fffff)|0x7f800000);
        x+=0x9e3779b9u;
    }
    uint32_t edges[]={0,0x80000000,1,0x80000001,0x007fffff,0x807fffff,0x00800000,0x80800000,0x3f800000,0xbf800000,0x7f7fffff,0xff7fffff,0x7f800000,0xff800000,0x7f800001,0xff800001,0x7fc00000,0xffc00000};
    for(unsigned i=0;i<sizeof edges/sizeof edges[0];i++)test(edges[i]);
    set_fpcr(1ull<<25);uint32_t payload=0xffc00001;float f;memcpy(&f,&payload,4);double d=rattle_widen(f);uint64_t got;memcpy(&got,&d,8);assert(got==0x7ff8000000000000ull);
    set_fpcr(oldcr);set_fpsr(oldsr);
    printf("%u native output + sticky FPSR comparisons match independent integer oracle.\n",checks);
    return 0;
}
