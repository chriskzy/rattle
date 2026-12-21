/* SPDX-License-Identifier: Apache-2.0 */
/* GCC/x86-64: gcc -O3 -mavx2 -frounding-math -Wall -Wextra -Werror trial.c -o trial */
#define _GNU_SOURCE
#include <immintrin.h>
#include <limits.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

typedef void (*kernel)(const int32_t *, float *, size_t);
__attribute__((noinline,noclone,optimize("no-tree-vectorize")))
static void scalar(const int32_t *restrict in, float *restrict out, size_t n) {
    for (size_t i=0;i<n;i++) out[i]=(float)in[i];
}
__attribute__((noinline,noclone))
static void automatic(const int32_t *restrict in, float *restrict out, size_t n) {
    for (size_t i=0;i<n;i++) out[i]=(float)in[i];
}
__attribute__((noinline,noclone,optimize("no-tree-vectorize")))
static void packed(const int32_t *restrict in, float *restrict out, size_t n) {
    for (;n>=8;n-=8,in+=8,out+=8)
        _mm256_storeu_ps(out,_mm256_cvtepi32_ps(_mm256_loadu_si256((const __m256i_u *)in)));
    for (size_t i=0;i<n;i++) out[i]=(float)in[i];
}
static const kernel arms[] = {scalar, automatic, packed};
static const char *names[] = {"scalar","auto","avx2"};

/* Independent integer construction of IEEE binary32 bits; no float arithmetic. */
static uint32_t oracle(int32_t x, unsigned mode) {
    const unsigned negative=x<0;
    uint32_t a=negative ? (uint32_t)-(int64_t)x : (uint32_t)x;
    if (!a) return 0;
    const unsigned exponent=31-(unsigned)__builtin_clz(a);
    unsigned e=exponent;
    uint32_t q;
    if (e<=23) q=a<<(23-e);
    else {
        const unsigned shift=e-23;
        const uint32_t rem=a&((UINT32_C(1)<<shift)-1), mid=UINT32_C(1)<<(shift-1);
        q=a>>shift;
        if ((mode==_MM_ROUND_NEAREST && (rem>mid || (rem==mid && (q&1)))) ||
            (rem && ((mode==_MM_ROUND_DOWN && negative) || (mode==_MM_ROUND_UP && !negative)))) {
            if (++q==(UINT32_C(1)<<24)) {q>>=1;e++;}
        }
    }
    return (negative<<31)|((e+127)<<23)|(q&UINT32_C(0x7fffff));
}
static uint32_t bits(float x) {uint32_t u;memcpy(&u,&x,sizeof u);return u;}
static uint32_t next(uint32_t u) {u^=u<<13;u^=u>>17;return u^(u<<5);}
static uint64_t now(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC_RAW,&t)) exit(4);
    return (uint64_t)t.tv_sec*UINT64_C(1000000000)+(uint64_t)t.tv_nsec;
}
static int cmp(const void *a,const void *b) {double x=*(const double*)a,y=*(const double*)b;return (x>y)-(x<y);}
static void bench(int32_t *in,float *out,size_t n,unsigned repeats) {
    enum { R=15 };
    double samples[3][R];
    printf("lanes=%zu,repeats=%u\n",n,repeats);
    for(unsigned round=0;round<R;round++) {
        for(unsigned position=0;position<3;position++) {
            const unsigned arm=(round+position)%3;
            arms[arm](in,out,n);
            const uint64_t t=now();
            for (unsigned j=0;j<repeats;j++) {
                arms[arm](in,out,n);
                __asm__ volatile(""::"r"(out):"memory");
            }
            samples[arm][round]=(double)(now()-t)/((double)n*repeats);
        }
    }
    for(unsigned i=0;i<3;i++) {
        qsort(samples[i],R,sizeof(double),cmp);
        printf("%s ns/lane median %.6f IQR %.6f %.6f\n",names[i],samples[i][7],samples[i][3],samples[i][11]);
    }
}
int main(void) {
    cpu_set_t allowed;
    CPU_ZERO(&allowed);
    if (!sched_getaffinity(0,sizeof allowed,&allowed)) {
        for (unsigned i=0;i<CPU_SETSIZE;i++) if (CPU_ISSET(i,&allowed)) {
            CPU_ZERO(&allowed);CPU_SET(i,&allowed);
            if (!sched_setaffinity(0,sizeof allowed,&allowed)) printf("pinned_cpu=%u\n",i);
            break;
        }
    }
    const size_t n=4*1024*1024;
    int32_t *in=aligned_alloc(64, (n+16)*sizeof(int32_t));
    float *out=aligned_alloc(64, (n+16)*sizeof(float));
    if(!in||!out) return 2;
    int32_t edges[]={0,1,-1,INT32_MIN,INT32_MIN+1,INT32_MAX,INT32_MAX-1,
        16777215,16777216,16777217,16777218,16777219,16777220,
        -16777215,-16777216,-16777217,-16777218,-16777219,-16777220,
        33554430,33554431,33554432,33554433,33554434,33554435,
        -33554430,-33554431,-33554432,-33554433,-33554434,-33554435};
    const size_t ne=sizeof edges/sizeof *edges;
    uint32_t prng=UINT32_C(0x832877ad);
    for(size_t i=0;i<n+16;i++) {
        prng=next(prng);
        if(i%32<ne && i<2048) in[i]=edges[i%32];
        else memcpy(in+i,&prng,sizeof prng);
    }
    const unsigned saved=_mm_getcsr();
    printf("initial_mxcsr=0x%x\n",saved);
    /* Set documented initial FP mode for primary timings; test other modes separately. */
    const unsigned modes[]={_MM_ROUND_NEAREST,_MM_ROUND_DOWN,_MM_ROUND_UP,_MM_ROUND_TOWARD_ZERO};
    uint64_t comparisons=0;
    for(unsigned m=0;m<4;m++) {
        _mm_setcsr(0x1f80|modes[m]);
        for(unsigned k=0;k<3;k++) {
            for(size_t off=0;off<8;off++) for(size_t len=0;len<=33;len++) {
                uint32_t sentinel=UINT32_C(0x7fc01234);
                for(size_t j=0;j<40;j++) memcpy(out+j,&sentinel,4);
                arms[k](in+off,out+1,len);
                if (bits(out[0])!=sentinel || bits(out[1+len])!=sentinel) return 3;
                for(size_t j=0;j<len;j++) {
                    if(bits(out[1+j])!=oracle(in[off+j],modes[m])) return 3;
                    comparisons++;
                }
            }
            _mm_setcsr(0x1f80|modes[m]);
            arms[k](in,out,262144+5);
            if (_mm_getcsr() != (0x1fa0|modes[m])) return 3;
            static const int32_t exact[] = {0,1,-1,16777216,INT32_MIN,2,-4,16};
            float exact_out[8];
            _mm_setcsr(0x1f80|modes[m]);
            arms[k](exact,exact_out,8);
            if (_mm_getcsr() != (0x1f80|modes[m])) return 3;
            for(size_t j=0;j<262144+5;j++) {
                if(bits(out[j])!=oracle(in[j],modes[m])) return 3;
                comparisons++;
            }
        }
    }
    printf("bit_exact_comparisons=%llu, modes=4, all_tail_lengths=0..33, input_offsets=0..7, MXCSR_inexact_matches\n",(unsigned long long)comparisons);
    _mm_setcsr(0x1f80);
    bench(in,out,2048,16384);
    bench(in,out,n,16);
    _mm_setcsr(saved);
    free(out);free(in);
    return 0;
}
