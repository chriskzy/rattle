/* SPDX-License-Identifier: Apache-2.0 */
/* Standalone Apple Silicon row-kernel prototype. No Rattle ABI or verifier claim. */
#include <arm_neon.h>
#include <inttypes.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static inline uint8x8_t pairs(uint8x16_t a,uint8x16_t b) {
    return vrshrn_n_u16(vpaddlq_u8(a)+vpaddlq_u8(b),2);
}

static inline uint8x8_t fused(uint8x16_t a,uint8x16_t b) {
    return vrshrn_n_u16(vpadalq_u8(vpaddlq_u8(a),b),2);
}

/* These rows receive prechecked arrays. Width is expressed in output pixels. */
static void row_scalar(const uint8_t *a,const uint8_t *b,uint8_t *d,size_t n) {
    for(size_t j=0;j<n;j++){
        const size_t x=2*j;
        d[j]=(uint8_t)((a[x]+a[x+1]+b[x]+b[x+1]+2u)/4u);
    }
}

static void row_stock(const uint8_t *a,const uint8_t *b,uint8_t *d,size_t n) {
    size_t i=0;
    for(;n-i>=8;i+=8)
        vst1_u8(d+i,pairs(vld1q_u8(a+2*i),vld1q_u8(b+2*i)));
    row_scalar(a+2*i,b+2*i,d+i,n-i);
}

static void row_fused(const uint8_t *a,const uint8_t *b,uint8_t *d,size_t n) {
    size_t i=0;
    for(;n-i>=8;i+=8)
        vst1_u8(d+i,fused(vld1q_u8(a+2*i),vld1q_u8(b+2*i)));
    row_scalar(a+2*i,b+2*i,d+i,n-i);
}

static void row_unrolled(const uint8_t *a,const uint8_t *b,uint8_t *d,size_t n) {
    size_t i=0;
    for(;n-i>=16;i+=16) {
        const size_t x=2*i;
        const uint8x8_t lo=fused(vld1q_u8(a+x),vld1q_u8(b+x));
        const uint8x8_t hi=fused(vld1q_u8(a+x+16),vld1q_u8(b+x+16));
        vst1q_u8(d+i,vcombine_u8(lo,hi));
    }
    row_fused(a+2*i,b+2*i,d+i,n-i);
}

typedef void (*row_fn)(const uint8_t *,const uint8_t *,uint8_t *,size_t);
typedef int (*plane_fn)(const uint8_t *,size_t,size_t,uint8_t *,size_t,size_t,size_t,size_t);

static int span(size_t stride,size_t width,size_t rows,size_t capacity,size_t *out) {
    if (!stride||stride<width||capacity<width||rows-1>(capacity-width)/stride) return 0;
    *out=(rows-1)*stride+width;
    return 1;
}

static int disjoint(const uint8_t *src,size_t used,uint8_t *dst,size_t written) {
    const uintptr_t s=(uintptr_t)src,d=(uintptr_t)dst;
    return s<=d ? d-s>=used : s-d>=written;
}

static int plane(row_fn fn,const uint8_t *src,size_t bytes,size_t stride,
                        uint8_t *dst,size_t cap,size_t dstride,size_t w,size_t h) {
    const size_t n=w/2, rows=h/2;
    size_t used,written;
    if(!n||!rows) return 1;
    if(!src||!dst||!span(stride,2*n,2*rows,bytes,&used)||
       !span(dstride,n,rows,cap,&written)||!disjoint(src,used,dst,written)) return 0;
    for(size_t y=0;y<rows;y++) {
        const uint8_t *a=src+2*y*stride;
        fn(a,a+stride,dst+y*dstride,n);
    }
    return 1;
}

#define WRAP(name,row) \
static int name(const uint8_t *src,size_t bytes,size_t stride,uint8_t *dst,size_t cap, \
                size_t dstride,size_t w,size_t h) {return plane(row,src,bytes,stride,dst,cap,dstride,w,h);}
WRAP(stock,row_stock)
WRAP(single,row_fused)
WRAP(double_vec,row_unrolled)

static uint32_t rnd(uint32_t *x) { *x^=*x<<13; *x^=*x>>17; *x^=*x<<5; return *x; }

static int check(void) {
    static const plane_fn variants[]={stock,single,double_vec};
    uint8_t s[19000],want[5000],d[5000],bad[24];
    uint32_t seed=71237;
    unsigned shapes=0;
    for(size_t w=0;w<=129;w++)for(size_t h=0;h<=21;h++){
        const size_t stride=w+3+rnd(&seed)%13,dstride=w/2+4+rnd(&seed)%9;
        const size_t used=(h/2)?(2*(h/2)-1)*stride+2*(w/2):0;
        const size_t written=(h/2)?(h/2-1)*dstride+w/2:0;
        for(size_t i=0;i<sizeof s;i+=1) s[i]=(uint8_t)rnd(&seed);
        memset(want,0xa7,sizeof want);
        for(size_t y=0;y<h/2;y++)row_scalar(s+1+2*y*stride,s+1+(2*y+1)*stride,want+3+y*dstride,w/2);
        for(size_t k=0;k<3;k++){
            memset(d,0xa7,sizeof d);
            if(!variants[k](s+1,used,stride,d+3,written,dstride,w,h)||memcmp(want,d,sizeof d))return 0;
            if(w>=2&&h>=2){
                memset(d,0xa7,sizeof d);
                if(variants[k](s+1,used-1,stride,d+3,written,dstride,w,h)||
                   variants[k](s+1,used,stride,d+3,written-1,dstride,w,h))return 0;
                for(size_t z=0;z<sizeof d;z++)if(d[z]!=0xa7)return 0;
            }
        }
        shapes++;
    }
    memset(bad,0x3b,sizeof bad);
    if(double_vec(bad,16,8,bad+1,12,4,8,2)||bad[1]!=0x3b||
       double_vec(bad,sizeof bad,SIZE_MAX,bad+16,8,2,4,4)||
       !double_vec(0,0,0,0,0,0,1,1))return 0;

    // Exhaustive bounded arithmetic check over every possible pair sum (0..510).
    unsigned checked=0;
    for(unsigned p=0;p<=510;p++)for(unsigned q=0;q<=510;q++){
        uint8_t av[16]={0},bv[16]={0},out[8];
        for(unsigned lane=0;lane<8;lane++){
            const unsigned a=(p+lane)%511,b=(q+lane*9)%511;
            av[2*lane]=(uint8_t)(a<256?a:255);av[2*lane+1]=(uint8_t)(a-av[2*lane]);
            bv[2*lane]=(uint8_t)(b<256?b:255);bv[2*lane+1]=(uint8_t)(b-bv[2*lane]);
        }
        vst1_u8(out,fused(vld1q_u8(av),vld1q_u8(bv)));
        for(unsigned lane=0;lane<8;lane++)
            if(out[lane]!=((unsigned)av[2*lane]+av[2*lane+1]+bv[2*lane]+bv[2*lane+1]+2u)/4u)return 0;
        checked+=8;
    }
    printf("%u shape/stride pairs, 3 arms; %u lane checks; short spans and overlap rejected\n",shapes,checked);
    return 1;
}

enum{W=3840,H=2160,Y=W*H,C=Y/4,N=Y+2*C,O=N/4,F=12};
static int frame(plane_fn f,const uint8_t *s,uint8_t *d){
    return f(s,Y,W,d,C,W/2,W,H)
        && f(s+Y,C,W/2,d+C,C/4,W/4,W/2,H/2)
        && f(s+Y+C,C,W/2,d+C+C/4,C/4,W/4,W/2,H/2);
}
static uint64_t ns(void){
    struct timespec t;
    if(clock_gettime(CLOCK_MONOTONIC,&t))abort();
    return (uint64_t)t.tv_sec*UINT64_C(1000000000)+t.tv_nsec;
}
static int bench(void) {
    uint8_t *s=malloc((size_t)N*F),*a=malloc(O),*b=malloc(O);
    const plane_fn variants[]={stock,single,double_vec};
    if(!s||!a||!b||fread(s,N,F,stdin)!=F)return 0;
    for(unsigned i=0;i<F;i++){
        const uint8_t *v=s+(size_t)N*i;
        if(!frame(stock,v,a))return 0;
        for(unsigned k=1;k<3;k++)if(!frame(variants[k],v,b)||memcmp(a,b,O))return 0;
    }
    puts("stock_ms,fused_ms,unrolled_ms");
    for(unsigned j=0;j<30;j++){
        double times[3];
        for(unsigned z=0;z<3;z++){
            const unsigned k=(j+z)%3; const uint64_t t=ns();
            for(unsigned i=0;i<F;i++)if(!frame(variants[k],s+(size_t)N*i,a))return 0;
            times[k]=(ns()-t)/1e6;
        }
        printf("%.6f,%.6f,%.6f\n",times[0],times[1],times[2]);
    }
    free(s);free(a);free(b);
    return 1;
}
int main(int argc,char **argv) {
    if(argc==1)return check()?0:1;
    if(argc==2 && !strcmp(argv[1],"--bench"))return bench()?0:1;
    return 2;
}
