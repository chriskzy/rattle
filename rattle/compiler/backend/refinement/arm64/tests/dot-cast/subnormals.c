/* SPDX-License-Identifier: Apache-2.0 */
/* Separately measured FP semantics. Does not change compiler/OS defaults. */
#include <arm_neon.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <time.h>

static uint64_t read_fpcr(void){uint64_t x;__asm__ volatile("mrs %0, fpcr":"=r"(x));return x;}
static void set_fpcr(uint64_t x){__asm__ volatile("msr fpcr, %0\nisb"::"r"(x):"memory");}
static uint32_t multiply_bits(uint32_t a,uint32_t b){
    uint32_t out[4];
    float32x4_t x=vreinterpretq_f32_u32(vdupq_n_u32(a));
    float32x4_t y=vreinterpretq_f32_u32(vdupq_n_u32(b));
    __asm__ volatile("fmul %0.4s, %0.4s, %1.4s":"+w"(x):"w"(y));
    vst1q_u32(out,vreinterpretq_u32_f32(x));
    return out[0];
}
static double ms(void) {
    struct timespec t;if(clock_gettime(CLOCK_MONOTONIC,&t))return -1;
    return t.tv_sec*1000.0+t.tv_nsec*1e-6;
}
static float run(uint32_t increment){
    float32x4_t a=vdupq_n_f32(0),b=a,c=a,d=a;
    float32x4_t p=vreinterpretq_f32_u32(vdupq_n_u32(increment)),one=vdupq_n_f32(1);
    for(unsigned i=0;i<2000000;i++){
        __asm__ volatile(
            "fmla %0.4s, %4.4s, %5.4s\n"
            "fmla %1.4s, %4.4s, %5.4s\n"
            "fmla %2.4s, %4.4s, %5.4s\n"
            "fmla %3.4s, %4.4s, %5.4s"
            :"+&w"(a),"+&w"(b),"+&w"(c),"+&w"(d):"w"(p),"w"(one));
    }
    return vgetq_lane_f32(a,0)+vgetq_lane_f32(b,1)+vgetq_lane_f32(c,2)+vgetq_lane_f32(d,3);
}
int main(void){
    const uint64_t fz=UINT64_C(1)<<24,original=read_fpcr();
    if(original!=0)return 2;
    unsigned failures=0;
    uint32_t actual[2][3];
    double samples[2][2][14];
    volatile float sink=0;
    for(unsigned i=0;i<2;i++){
        set_fpcr(i?fz:0);
        actual[i][0]=multiply_bits(0x00000001u,0x40000000u);
        actual[i][1]=multiply_bits(0x80000001u,0x40000000u);
        actual[i][2]=multiply_bits(0x00800000u,0x3f000000u);
        set_fpcr(original);
    }
    const uint32_t expected[2][3]={{2,0x80000002u,0x00400000u},{0,0x80000000u,0}};
    failures+=memcmp(actual,expected,sizeof actual)!=0;
    fprintf(stderr,"FPCR save/restore; exact subnormal words %08x %08x %08x; opt-in flush words %08x %08x %08x\n",
        actual[0][0],actual[0][1],actual[0][2],actual[1][0],actual[1][1],actual[1][2]);
    if(failures)return 3;
    for(unsigned n=0;n<14;n++)for(unsigned j=0;j<4;j++){
        const unsigned p=(j+n)%4,arm=p&1,sub=p>>1;
        set_fpcr(arm?fz:0);
        const double s=ms();
        sink=run(sub?0x00000001u:0x3a800000u);
        samples[sub][arm][n]=ms()-s;
        set_fpcr(original);
    }
    if(read_fpcr()!=original)return 4;
    puts("input,mode,round,ms");
    for(unsigned i=0;i<2;i++)for(unsigned a=0;a<2;a++)for(unsigned r=0;r<14;r++)
        printf("%s,%s,%u,%.6f\n",i?"subnormal":"normal",a?"flush":"ieee",r,samples[i][a][r]);
    (void)sink;
    return 0;
}
