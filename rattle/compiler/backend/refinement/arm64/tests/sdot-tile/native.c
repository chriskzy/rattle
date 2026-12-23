// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <assert.h>
#include <string.h>
#include <time.h>
#include <sys/mman.h>
#include <unistd.h>
#include <arm_neon.h>
extern void rattle_tile(const int8_t*,const int8_t*,int32_t*);
extern void rattle_movi(const int8_t*,const int8_t*,int32_t*);
extern void rattle_xor(const int8_t*,const int8_t*,int32_t*);
extern void rattle_serial(const int8_t*,const int8_t*,int32_t*);
extern void rust_serial(const int8_t*,const int8_t*,int32_t*);
extern void rust_tile(const int8_t*,const int8_t*,int32_t*);
__attribute__((noinline)) static void c_tile(const int8_t*a,const int8_t*b,int32_t*out){
    int32x4_t zero=vdupq_n_s32(0),p0=vdotq_s32(zero,vld1q_s8(a),vld1q_s8(b)),
      p1=vdotq_s32(zero,vld1q_s8(a+16),vld1q_s8(b+16)),
      p2=vdotq_s32(zero,vld1q_s8(a+32),vld1q_s8(b+32)),
      p3=vdotq_s32(zero,vld1q_s8(a+48),vld1q_s8(b+48));
    vst1q_s32(out,vaddq_s32(vaddq_s32(p0,p1),vaddq_s32(p2,p3)));
}
typedef void (*tile_fn)(const int8_t*,const int8_t*,int32_t*);
static tile_fn funcs[7]={rattle_tile,rust_tile,c_tile,rattle_serial,rust_serial,rattle_xor,rattle_movi};
static uint64_t rng=0xe7c4b20190ULL,checks;
static uint64_t next(void){rng^=rng<<13;rng^=rng>>7;rng^=rng<<17;return rng;}
static int32_t signed8(uint8_t x){return x<128?x:(int32_t)x-256;}
static void verify(const uint8_t*a,const uint8_t*b){
    int32_t exp[4]={0},buf[6];
    uint8_t aa[64],bb[64];memcpy(aa,a,64);memcpy(bb,b,64);
    for(int i=0;i<64;i++)exp[(i%16)/4]+=signed8(a[i])*signed8(b[i]);
    for(int m=0;m<7;m++){
        buf[0]=0x12345678;buf[5]=0x76543210;
        funcs[m]((const int8_t*)a,(const int8_t*)b,buf+1);
        for(int j=0;j<4;j++){assert(buf[j+1]==exp[j]);checks++;}
        assert(buf[0]==0x12345678 && buf[5]==0x76543210);
        assert(!memcmp(aa,a,64)&&!memcmp(bb,b,64));
    }
}
// Guard both ends of each independently allocated page; native tests
// touch precisely the 64-byte input and 16-byte output contracts.
static uint8_t* guarded(size_t n){
    uint8_t *p=mmap(NULL,3*n,PROT_NONE,MAP_PRIVATE|MAP_ANON,-1,0);
    assert(p!=MAP_FAILED && mprotect(p+n,n,PROT_READ|PROT_WRITE)==0);
    return p;
}
static void check_guards(void){
    size_t page=(size_t)sysconf(_SC_PAGESIZE);
    assert(page>=64);
    uint8_t *ap=guarded(page),*bp=guarded(page),*op=guarded(page);
    for(unsigned side=0;side<2;side++){
        uint8_t *a=ap+page+(side?page-64:0),*b=bp+page+(side?page-64:0);
        int32_t *o=(int32_t*)(op+page+(side?page-16:0));
        int32_t exp[4]={0};
        for(int i=0;i<64;i++){a[i]=next();b[i]=next();exp[(i%16)/4]+=signed8(a[i])*signed8(b[i]);}
        for(unsigned m=0;m<7;m++){
            funcs[m]((const int8_t*)a,(const int8_t*)b,o);
            assert(!memcmp(o,exp,16)); checks+=4;
        }
    }
    assert(munmap(ap,3*page)==0 && munmap(bp,3*page)==0 && munmap(op,3*page)==0);
}
// All input words precede store: exact leaf supports output overlapping its
// first input. No alias promise for other runtime layers.
static void check_alias(void){
    union {uint8_t bytes[64]; int32_t aligned[16];} a;
    uint8_t b[64],old[64],actual[16];
    int32_t exp[4]={0};
    for(int i=0;i<64;i++){a.bytes[i]=next();b[i]=next();old[i]=a.bytes[i];exp[(i%16)/4]+=signed8(a.bytes[i])*signed8(b[i]);}
    rattle_movi((const int8_t*)a.bytes,(const int8_t*)b,a.aligned+4);
    memcpy(actual,a.bytes+16,16);assert(!memcmp(actual,exp,16));
    assert(!memcmp(a.bytes,old,16)&&!memcmp(a.bytes+32,old+32,32));checks+=4;
}
static volatile int64_t sink;
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
int main(void){
    uint8_t a[80],b[80];
    for(unsigned p=0;p<65536;p++){
        for(unsigned i=0;i<80;i++){a[i]=(uint8_t)(p>>8);b[i]=(uint8_t)p;}
        // Lane-specific perturbation prevents symmetric result masking.
        a[p%64]=(uint8_t)(p>>3);
        b[(p*13)%64]=(uint8_t)(p>>7);
        verify(a,b);
    }
    for(unsigned i=0;i<65536;i++){
        for(unsigned j=0;j<80;j++){a[j]=next();b[j]=next();}
        verify(a+i%16,b+(15-i%16));
    }
    for(unsigned x=0;x<3;x++)for(unsigned y=0;y<3;y++){
        const uint8_t edges[3]={0,127,128};
        memset(a,edges[x],80);memset(b,edges[y],80);verify(a,b);
    }
    check_guards(); check_alias();
    printf("native_lane_checks,%llu\n",(unsigned long long)checks);
    printf("round,method,ns_per_tile\n");
    for(unsigned r=0;r<21;r++)for(unsigned m=0;m<7;m++){
        unsigned method=(r+m)%7;int32_t out[4];int64_t acc=0;
        for(unsigned j=0;j<100;j++)funcs[method]((const int8_t*)a+j%16,(const int8_t*)b+j%16,out);
        double t=now();
        for(unsigned j=0;j<300000;j++){funcs[method]((const int8_t*)a+j%16,(const int8_t*)b+j%16,out);acc+=out[j%4];}
        printf("%u,%u,%.5f\n",r,method,(now()-t)*1e9/300000);sink+=acc;
    }
}
