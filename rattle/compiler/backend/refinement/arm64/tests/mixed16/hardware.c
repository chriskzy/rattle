/* SPDX-License-Identifier: Apache-2.0 */
/* Generate AnTT obligations from native Apple arm64 mixed arithmetic. */
#include <arm_neon.h>
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static uint32_t rng=0x718364e9;
static uint32_t next(void){rng^=rng<<13;rng^=rng>>17;rng^=rng<<5;return rng;}
static void v16(const uint16_t a[8]){
    fputs("0x",stdout);for(int j=7;j>=0;j--)printf("%04x",(unsigned)a[j]);
}
static void v32(const uint32_t a[4]){
    fputs("0x",stdout);for(int j=3;j>=0;j--)printf("%08" PRIx32,a[j]);
}
static uint32_t canon_nan(uint32_t n){
    return (n&0x7fffffff)>0x7f800000?0x7fc00000:n;
}

int main(int argc,char **argv){
    uint64_t fpcr;
    __asm__ volatile("mrs %0, fpcr" : "=r"(fpcr));
    if(fpcr){fprintf(stderr,"requires default FPCR, got %" PRIx64 "\n",fpcr);return 2;}
    const int wrong=argc==2&&!strcmp(argv[1],"--mutate");
    if(argc!=1&&!wrong)return 2;
    static const uint16_t special16[]={0,0x8000,1,0x3ff,0x400,0x3c00,0xbc00,0x7bff,0x7c00,0xfc00,0x7c01,0x7e55};
    static const uint32_t special32[]={0,0x80000000,1,0x007fffff,0x00800000,0x3f800000,0x4b800000,0x7f7fffff,0x7f800000,0xff800000,0x7f800001,0x7fc00000};
    puts("from std.Bool use false, true\n"
         "from std.Path use refl, \xe2\x97\x8c\xe2\x89\xa1\xe2\x97\x8c\n"
         "from RattleArm64.Simd use vec_mixed_madd, vec_uaddlp8, vec_rshrn16");
    for(unsigned i=0;i<256;i++){
        uint16_t a[8],b[8];uint32_t c[4],out[4];
        for(unsigned j=0;j<8;j++){
            a[j]=i<64?special16[(i+j)%12]:(uint16_t)next();
            b[j]=i<64?special16[(i*7+j*5+1)%12]:(uint16_t)next();
        }
        for(unsigned j=0;j<4;j++)c[j]=i<64?special32[(i*5+j*3)%12]:next();
        float16x8_t x=vreinterpretq_f16_u16(vld1q_u16(a));
        float16x8_t y=vreinterpretq_f16_u16(vld1q_u16(b));
        float32x4_t z=vreinterpretq_f32_u32(vld1q_u32(c));
        for(unsigned k=0;k<4;k++){
            float32x4_t z1;
            switch(k){
                case 0:z1=vfmlalq_low_f16(z,x,y);break;
                case 1:z1=vfmlalq_high_f16(z,x,y);break;
                case 2:z1=vfmlslq_low_f16(z,x,y);break;
                default:z1=vfmlslq_high_f16(z,x,y);break;
            }
            vst1q_u32(out,vreinterpretq_u32_f32(z1));
            for(unsigned j=0;j<4;j++)out[j]=canon_nan(out[j]);
            if(wrong&&i==0&&k==1)out[0]^=1;
            printf("pub hardware_%u_%u : vec_mixed_madd %s %s ",i,k,k&2?"true":"false",k&1?"true":"false");
            v16(a);putchar(' ');v16(b);putchar(' ');v32(c);fputs(" \xe2\x89\xa1 ",stdout);v32(out);
            printf("\nhardware_%u_%u = refl\n",i,k);
        }
    }
    for(unsigned i=0;i<128;i++) {
        uint16_t in[8],acc[8],out[8];
        for(unsigned j=0;j<8;j++){in[j]=(uint16_t)next();acc[j]=(uint16_t)next();}
        uint16x8_t v=vld1q_u16(in),z=vld1q_u16(acc);
        uint8x16_t u=vreinterpretq_u8_u16(v);
        for(unsigned k=0;k<2;k++){
            vst1q_u16(out,k?vpadalq_u8(z,u):vpaddlq_u8(u));
            printf("pub pair_%u_%u : vec_uaddlp8 %s ",i,k,k?"true":"false");
            v16(in);putchar(' ');v16(acc);fputs(" \xe2\x89\xa1 ",stdout);v16(out);
            printf("\npair_%u_%u = refl\n",i,k);
        }
        #define NARROW(n) do { \
            uint8x8_t low=vrshrn_n_u16(v,n); \
            uint8x16_t high=vrshrn_high_n_u16(vget_low_u8(vreinterpretq_u8_u16(z)),v,n); \
            vst1q_u16(out,vreinterpretq_u16_u8(vcombine_u8(low,vdup_n_u8(0)))); \
            printf("pub narrow_%u_%u : vec_rshrn16 false %u ",i,(unsigned)n,(unsigned)n); \
            v16(in);putchar(' ');v16(acc);fputs(" \xe2\x89\xa1 ",stdout);v16(out); \
            printf("\nnarrow_%u_%u = refl\n",i,(unsigned)n); \
            vst1q_u16(out,vreinterpretq_u16_u8(high)); \
            printf("pub narrow_high_%u_%u : vec_rshrn16 true %u ",i,(unsigned)n,(unsigned)n); \
            v16(in);putchar(' ');v16(acc);fputs(" \xe2\x89\xa1 ",stdout);v16(out); \
            printf("\nnarrow_high_%u_%u = refl\n",i,(unsigned)n); \
        } while(0)
        NARROW(1); NARROW(2); NARROW(3); NARROW(4);
        NARROW(5); NARROW(6); NARROW(7); NARROW(8);
        #undef NARROW
    }
    return 0;
}
