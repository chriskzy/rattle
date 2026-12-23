// SPDX-License-Identifier: Apache-2.0
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <string.h>

extern float rattle_add_s(float,float),rattle_sub_s(float,float),rattle_mul_s(float,float),rattle_div_s(float,float);
extern float rust_add_s(float,float),rust_sub_s(float,float),rust_mul_s(float,float),rust_div_s(float,float);
extern double rattle_add_d(double,double),rattle_sub_d(double,double),rattle_mul_d(double,double),rattle_div_d(double,double);
extern double rust_add_d(double,double),rust_sub_d(double,double),rust_mul_d(double,double),rust_div_d(double,double);
static float(*const rattle_s[])(float,float)={rattle_add_s,rattle_sub_s,rattle_mul_s,rattle_div_s};
static float(*const rust_s[])(float,float)={rust_add_s,rust_sub_s,rust_mul_s,rust_div_s};
static double(*const rattle_d[])(double,double)={rattle_add_d,rattle_sub_d,rattle_mul_d,rattle_div_d};
static double(*const rust_d[])(double,double)={rust_add_d,rust_sub_d,rust_mul_d,rust_div_d};
static uint64_t fpsr(void){uint64_t x;asm volatile("mrs %0,fpsr":"=r"(x));return x;}
static uint64_t fpcr(void){uint64_t x;asm volatile("mrs %0,fpcr":"=r"(x));return x;}
static void set_fpsr(uint64_t x){asm volatile("msr fpsr,%0"::"r"(x):"memory");}
static void set_fpcr(uint64_t x){asm volatile("msr fpcr,%0"::"r"(x):"memory");}
typedef struct {uint64_t width,op,a,b,want,raised;} case_t;

static void check(case_t c,unsigned seed){
    uint64_t wantstatus=seed|c.raised,got[2],status[2];
    assert(c.op<4);
    if(c.width==32){
        uint32_t a=(uint32_t)c.a,b=(uint32_t)c.b,out;float x,y,z;
        memcpy(&x,&a,4);memcpy(&y,&b,4);
        set_fpsr(seed);z=rattle_s[c.op](x,y);memcpy(&out,&z,4);got[0]=out;status[0]=fpsr();
        set_fpsr(seed);z=rust_s[c.op](x,y);memcpy(&out,&z,4);got[1]=out;status[1]=fpsr();
    }else{
        assert(c.width==64);double x,y,z;
        memcpy(&x,&c.a,8);memcpy(&y,&c.b,8);
        set_fpsr(seed);z=rattle_d[c.op](x,y);memcpy(&got[0],&z,8);status[0]=fpsr();
        set_fpsr(seed);z=rust_d[c.op](x,y);memcpy(&got[1],&z,8);status[1]=fpsr();
    }
    for(unsigned i=0;i<2;i++)if(got[i]!=c.want || status[i]!=wantstatus){
        fprintf(stderr,"variant=%u width=%llu op=%llu %016llx %016llx expected %016llx/%llx got %016llx/%llx\n",
            i,c.width,c.op,c.a,c.b,c.want,wantstatus,got[i],status[i]);exit(1);
    }
}
int main(int argc,char**argv){
    assert(argc==2);FILE*in=fopen(argv[1],"rb");assert(in!=NULL);
    uint64_t oldcr=fpcr(),oldsr=fpsr();set_fpcr(0);
    unsigned count=0;case_t c;
    while(fread(&c,sizeof c,1,in)==1){check(c,count%32);++count;}
    assert(feof(in));fclose(in);
    /* Explicit nondefault FPCR invalidates the proof domain. */
    set_fpcr(1ull<<25);uint32_t payload=0xffc01234;float x;memcpy(&x,&payload,4);
    float z=rattle_add_s(x,1.0f);uint32_t got;memcpy(&got,&z,4);assert(got==0x7fc00000);
    set_fpcr(oldcr);set_fpsr(oldsr);
    printf("%u native output + FPSR comparisons passed (%u independent cases, two implementations).\n",count*2,count);
    return 0;
}
