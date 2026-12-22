/* SPDX-License-Identifier: Apache-2.0 */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <inttypes.h>
#define EXTERN(T,F,n) extern F rattle_##n(T);
EXTERN(int32_t,float,i32_f32) EXTERN(int32_t,double,i32_f64)
EXTERN(uint32_t,float,u32_f32) EXTERN(uint32_t,double,u32_f64)
EXTERN(int64_t,float,i64_f32) EXTERN(int64_t,double,i64_f64)
EXTERN(uint64_t,float,u64_f32) EXTERN(uint64_t,double,u64_f64)
static uint64_t status(void){uint64_t x; __asm__ volatile("mrs %0, fpsr":"=r"(x)); return x;}
static void set_status(uint64_t x){__asm__ volatile("msr fpsr, %0"::"r"(x):"memory");}
static uint64_t fpcr(void){uint64_t x; __asm__ volatile("mrs %0, fpcr":"=r"(x)); return x;}
static void set_fpcr(uint64_t x){__asm__ volatile("msr fpcr, %0; isb"::"r"(x):"memory");}
static uint64_t next(void){ static uint64_t r=0xd3c409be1234fe90ull; r^=r<<13;r^=r>>7;r^=r<<17;return r; }
// Independent integer-only IEEE RNE encoder. Exactly rounds ties-to-even.
static uint64_t oracle(uint64_t value,unsigned width,unsigned is_signed,unsigned p,unsigned *inexact){
    const uint64_t mask=width==32?UINT32_MAX:UINT64_MAX;
    value &= mask;
    const unsigned negative=is_signed&&(value>>(width-1));
    const uint64_t magnitude=negative?(-value)&mask:value;
    *inexact=0;
    if(magnitude==0)return 0;
    unsigned e=63-__builtin_clzll(magnitude), shift=e>=p?e-p+1:0;
    uint64_t sig=shift?magnitude>>shift:magnitude<<(p-1-e);
    if(shift){const uint64_t half=UINT64_C(1)<<(shift-1), lost=magnitude&((UINT64_C(1)<<shift)-1);
        *inexact=lost!=0;
        if(lost>half ||(lost==half&&(sig&1)))sig++;
        if(sig==(UINT64_C(1)<<p)){sig>>=1;e++;}}
    return ((uint64_t)negative << (p==24?31:63)) | ((uint64_t)(e+(p==24?127:1023))<<(p-1)) | (sig&((UINT64_C(1)<<(p-1))-1));
}
static size_t count;
static size_t cases;
// Result and input bit widths differ for mixed-width signatures.
#define TEST_MIX(T,F,I,U,name,width,signedness,p) do { \
    T input; I input_bits=(I)bits; memcpy(&input,&input_bits,sizeof input); \
    unsigned ix; uint64_t want=oracle(bits,width,signedness,p,&ix); \
    uint64_t initial=(cases&1)?1:17; set_status(initial); \
    F got=rattle_##name(input); U result; memcpy(&result,&got,sizeof got); \
    uint64_t st=status(); if((uint64_t)result!=want||st!=(initial|(ix?16:0))){ \
      fprintf(stderr,#name " input=%016" PRIx64 " got=%016" PRIx64 " want=%016" PRIx64 " status=%" PRIu64 " expected=%" PRIu64 "\n",bits,(uint64_t)result,want,st,initial|(ix?16:0));return 0;} count++; \
}while(0)
static int check(uint64_t bits){
    cases++;
    TEST_MIX(int32_t,float,uint32_t,uint32_t,i32_f32,32,1,24);
    TEST_MIX(int32_t,double,uint32_t,uint64_t,i32_f64,32,1,53);
    TEST_MIX(uint32_t,float,uint32_t,uint32_t,u32_f32,32,0,24);
    TEST_MIX(uint32_t,double,uint32_t,uint64_t,u32_f64,32,0,53);
    TEST_MIX(int64_t,float,uint64_t,uint32_t,i64_f32,64,1,24);
    TEST_MIX(int64_t,double,uint64_t,uint64_t,i64_f64,64,1,53);
    TEST_MIX(uint64_t,float,uint64_t,uint32_t,u64_f32,64,0,24);
    TEST_MIX(uint64_t,double,uint64_t,uint64_t,u64_f64,64,0,53);
    return 1;
}
int main(void){
    uint64_t saved_fpcr=fpcr(),saved_fpsr=status();set_fpcr(0);
    int ok=1;
    for(uint64_t i=0;i<65536&&ok;i++)ok=check(i)&&check(-i)&&check(next());
    for(unsigned k=0;k<64&&ok;k++)for(int j=-128;j<129&&ok;j++)ok=check((UINT64_C(1)<<k)+(uint64_t)j)&&check(-((UINT64_C(1)<<k)+(uint64_t)j));
    set_fpcr(UINT64_C(1)<<22);float upward=rattle_i32_f32(16777217);uint32_t b;memcpy(&b,&upward,4);
    set_fpcr(saved_fpcr);set_status(saved_fpsr);
    if(!ok||b!=0x4b800001)return 1;
    printf("%zu scalar cast results and sticky FPSR checks matched independent integer oracle; upward FPCR control differs as expected.\n",count);
}
