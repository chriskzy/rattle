/* SPDX-License-Identifier: Apache-2.0 */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

extern void rattle_mixed16_tile(const uint16_t a[4],const uint16_t b[8],float acc[32]);
extern void rattle_box32(const uint8_t a[32],const uint8_t b[32],uint8_t out[16]);
static uint32_t rng=0x31bf623;
static uint16_t halfbits(void){
    rng^=rng<<13;rng^=rng>>17;rng^=rng<<5;
    uint16_t bits=(uint16_t)rng;
    if((bits&0x7c00)==0x7c00)bits^=0x0400;
    return bits;
}
static float to_f32(uint16_t bits){
    _Float16 h;memcpy(&h,&bits,2);return (float)h;
}
int main(void){
    uint64_t fpcr;
    __asm__ volatile("mrs %0, fpcr" : "=r"(fpcr));
    if(fpcr)return 2;
    unsigned count=0;
    const uint32_t sentinel=0x7f7a6b5c;
    uint32_t guards[2];
    for(unsigned seed=0;seed<256;seed++){
        float storage[34],want[32];
        memcpy(storage,&sentinel,4);memcpy(storage+33,&sentinel,4);
        for(unsigned i=0;i<32;i++)want[i]=storage[i+1]=to_f32(halfbits());
        for(unsigned k=0;k<1+seed%17;k++){
            uint16_t a[4],b[8];
            for(unsigned i=0;i<4;i++)a[i]=halfbits();
            for(unsigned j=0;j<8;j++)b[j]=halfbits();
            for(unsigned i=0;i<4;i++)for(unsigned j=0;j<8;j++)
                want[i*8+j]+=to_f32(a[i])*to_f32(b[j]);
            rattle_mixed16_tile(a,b,storage+1);
            memcpy(guards,storage,4);memcpy(guards+1,storage+33,4);
            if(memcmp(want,storage+1,sizeof(want))||guards[0]!=sentinel||guards[1]!=sentinel){
                fprintf(stderr,"tile or boundary mismatch at seed %u, reduction step %u\n",seed,k);
                return 1;
            }
            count+=32;
        }
    }
    printf("%u FP32 tile values matched after each reduction step; output bounds intact.\n",count);
    // Serial FP32 accumulation is observable: (2^30 + 1) - 2^30 is 0,
    // but reducing the large products together first gives 1.
    const uint16_t x[3]={0x7800,0x3c00,0xf800}, y[3]={0x7800,0x3c00,0x7800};
    float order[32]={0},grouped[32]={0};
    for(unsigned k=0;k<3;k++){
        const unsigned r=(k==0?0:k==1?2:1);
        uint16_t a[4],b[8],a2[4],b2[8];
        for(unsigned i=0;i<4;i++){a[i]=x[k];a2[i]=x[r];}
        for(unsigned j=0;j<8;j++){b[j]=y[k];b2[j]=y[r];}
        rattle_mixed16_tile(a,b,order);
        rattle_mixed16_tile(a2,b2,grouped);
    }
    for(unsigned i=0;i<32;i++)if(order[i]!=0.0f||grouped[i]!=1.0f)return 5;
    puts("Reduction order distinguished: serial result 0, regrouped result 1.");
    unsigned pixels=0;
    for(unsigned i=0;i<4096;i++){
        uint8_t a[32],b[32],out[18];
        for(unsigned j=0;j<32;j++){a[j]=(uint8_t)halfbits(); b[j]=(uint8_t)halfbits();}
        if(i<2){memset(a,i?255:0,sizeof a);memset(b,i?255:0,sizeof b);}
        memset(out,0xba,sizeof out);
        rattle_box32(a,b,out+1);
        if(out[0]!=0xba||out[17]!=0xba)return 3;
        for(unsigned j=0;j<16;j++)
            if(out[1+j]!=(a[2*j]+a[2*j+1]+b[2*j]+b[2*j+1]+2u)/4u)return 4;
        pixels+=16;
    }
    printf("%u generated NEON box outputs matched the scalar oracle; output bounds intact.\n",pixels);
    return 0;
}
