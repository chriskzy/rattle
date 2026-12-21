/* SPDX-License-Identifier: Apache-2.0 */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

typedef void (*dot)(const uint8_t[16],const uint8_t[16],uint32_t[4]);
extern void rattle_usdot(const uint8_t[16],const uint8_t[16],uint32_t[4]);
extern void rattle_sdot(const uint8_t[16],const uint8_t[16],uint32_t[4]);
extern void rattle_udot(const uint8_t[16],const uint8_t[16],uint32_t[4]);
extern void rattle_scvtf(const uint32_t[4],float[4]);
extern void rattle_ucvtf(const uint32_t[4],float[4]);
static uint32_t rng=0x7024ea43;
static uint32_t next(void){rng^=rng<<13;rng^=rng>>17;rng^=rng<<5;return rng;}
static int read8(uint8_t b,int signed_byte){return signed_byte&&b>=128?(int)b-256:b;}

static int check_cast_environment(void)
{
    const uint32_t inexact[4] = {16777217u, 0, 0, 0};
    const uint32_t exact[4] = {16777216u, 0, 0, 0};
    float out[4];
    uint32_t nearest, upward;
    uint64_t old_status, exact_status, rounded_status;
    __asm__ volatile("mrs %0, fpsr" : "=r"(old_status));
    __asm__ volatile("msr fpsr, %0" :: "r"(UINT64_C(1)) : "memory");
    rattle_scvtf(exact, out);
    __asm__ volatile("mrs %0, fpsr" : "=r"(exact_status));
    rattle_scvtf(inexact, out);
    __asm__ volatile("mrs %0, fpsr" : "=r"(rounded_status));
    memcpy(&nearest, out, sizeof nearest);
    __asm__ volatile("msr fpcr, %0; isb" :: "r"(UINT64_C(1) << 22) : "memory");
    rattle_scvtf(inexact, out);
    memcpy(&upward, out, sizeof upward);
    __asm__ volatile("msr fpcr, xzr; isb; msr fpsr, %0" :: "r"(old_status) : "memory");
    if (nearest != 0x4b800000u || upward != 0x4b800001u
        || exact_status != 1 || rounded_status != 17) {
        fprintf(stderr, "Unexpected cast environment: %08x %08x, FPSR %llu %llu\n",
            nearest, upward, (unsigned long long)exact_status, (unsigned long long)rounded_status);
        return 0;
    }
    puts("Emitted SCVTF honors FPCR direction and sets sticky FPSR IXC.");
    return 1;
}
int main(void){
    uint64_t fpcr;
    __asm__ volatile("mrs %0, fpcr" : "=r"(fpcr));
    if(fpcr)return 2;
    if(!check_cast_environment())return 6;
    const dot funcs[]={rattle_usdot,rattle_sdot,rattle_udot};
    const uint32_t cases[]={0,1,0x80000000u,0xffffffffu,0x7fffffffu,16777217,16777219,0xfeffffffu};
    size_t dots=0, casts=0;
    for(unsigned i=0;i<65536;i++){
        uint8_t a[16],b[16];
        uint32_t u[4];
        for(unsigned j=0;j<16;j++){
            a[j]=i<256?(uint8_t)(i+j):(uint8_t)next();
            b[j]=i<256?(uint8_t)(i^0x80u):(uint8_t)next();
        }
        for(unsigned j=0;j<4;j++)u[j]=(i<8)?cases[(i+j)%8]:next();
        for(unsigned k=0;k<3;k++){
            uint32_t out[6]={0xcafebabeu,0,0,0,0,0xcafebabeu};
            memcpy(out+1,u,sizeof u);
            funcs[k](a,b,out+1);
            if(out[0]!=0xcafebabeu||out[5]!=0xcafebabeu)return 3;
            for(unsigned j=0;j<4;j++){
                uint32_t want=u[j];
                for(unsigned p=0;p<4;p++)
                    want+=(uint32_t)(read8(a[4*j+p],k==1)*read8(b[4*j+p],k!=2));
                if(want!=out[j+1])return 4;
                dots++;
            }
        }
        float fs[4],fu[4];rattle_scvtf(u,fs);rattle_ucvtf(u,fu);
        for(unsigned j=0;j<4;j++){
            int32_t signed_value;
            memcpy(&signed_value,&u[j],4);
            const float expected_s=(float)signed_value,expected_u=(float)u[j];
            if(memcmp(&expected_s,fs+j,4)||memcmp(&expected_u,fu+j,4))return 5;
            casts+=2;
        }
    }
    printf("%zu dot lanes and %zu packed conversions matched the scalar oracles.\n",dots,casts);
    return 0;
}
