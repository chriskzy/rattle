/* SPDX-License-Identifier: LicenseRef-MITNC-1.0 */
#include <arm_neon.h>
#include <stdint.h>
#include <stdio.h>
#include <assert.h>
static inline uint64_t fpsr(void){uint64_t x;__asm__ volatile("mrs %0, fpsr":"=r"(x));return x;}
static inline void setfpsr(uint64_t x){__asm__ volatile("msr fpsr, %0"::"r"(x));}
static inline uint32x4_t mla(uint32x4_t a,uint32x4_t b,uint32x4_t c){__asm__ volatile("mla %0.4s, %1.4s, %2.4s":"+w"(a):"w"(b),"w"(c));return a;}
static inline uint32x4_t mla_alias(uint32x4_t a,uint32x4_t b){__asm__ volatile("mla %0.4s, %0.4s, %1.4s":"+w"(a):"w"(b));return a;}
#define USRA(N) static inline uint32x4_t usra##N(uint32x4_t a,uint32x4_t b){__asm__ volatile("usra %0.4s, %1.4s, #" #N:"+w"(a):"w"(b));return a;}
USRA(1) USRA(24) USRA(32)
static inline uint32x4_t usra_alias(uint32x4_t a){__asm__ volatile("usra %0.4s, %0.4s, #24":"+w"(a));return a;}
static uint64_t rng=1;
static uint32_t rand32(void){rng=rng*6364136223846793005ULL+1;return rng>>32;}
int main(void){uint64_t saved=fpsr(),checks=0,status_checks=0;uint32_t special[]={0,1,0xffffffffu,0xfffffffeu,0x80000000u,0x7fffffffu,0x00ffffffu,0x01000000u};
for(uint32_t i=0;i<262144;i++){uint32_t a[4],b[4],c[4],o[6][4];for(int j=0;j<4;j++){a[j]=i<512?special[(i+j)%8]:rand32();b[j]=i<512?special[(i/8+j)%8]:rand32();c[j]=i<512?special[(i/64+j)%8]:rand32();}
uint64_t status=(i%2?0x08000000:0)|(i%3?0x1f:0);setfpsr(status);uint64_t want=fpsr();
uint32x4_t av=vld1q_u32(a),bv=vld1q_u32(b),cv=vld1q_u32(c);
vst1q_u32(o[0],mla(av,bv,cv));assert(fpsr()==want);status_checks++;
vst1q_u32(o[1],mla_alias(av,bv));assert(fpsr()==want);status_checks++;
vst1q_u32(o[2],usra1(av,bv));assert(fpsr()==want);status_checks++;
vst1q_u32(o[3],usra24(av,bv));assert(fpsr()==want);status_checks++;
vst1q_u32(o[4],usra32(av,bv));assert(fpsr()==want);status_checks++;
vst1q_u32(o[5],usra_alias(av));assert(fpsr()==want);status_checks++;
for(int j=0;j<4;j++){assert(o[0][j]==a[j]+b[j]*c[j]);assert(o[1][j]==a[j]+a[j]*b[j]);assert(o[2][j]==a[j]+(b[j]>>1));assert(o[3][j]==a[j]+(b[j]>>24));assert(o[4][j]==a[j]);assert(o[5][j]==a[j]+(a[j]>>24));checks+=6;}}
setfpsr(saved);printf("%llu lane checks; %llu FPSR checks\n",(unsigned long long)checks,(unsigned long long)status_checks);}
