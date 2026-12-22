// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dlfcn.h>
#include <assert.h>
typedef uint32_t(*u32func)(uint32_t);typedef uint64_t(*u64func)(uint64_t);typedef uint32_t(*binfunc)(uint32_t,uint32_t);typedef int32_t(*s32func)(int32_t);
static uint64_t cases;
static int32_t signed_bits(uint32_t x){int32_t y;memcpy(&y,&x,4);return y;}
static void verify(void *h,uint64_t x,uint32_t b){uint32_t a=(uint32_t)x;
#define CHECK32(name, expected) do{u32func f=(u32func)dlsym(h,name);assert(f&&f(a)==(uint32_t)(expected));cases++;}while(0)
#define CHECK64(name, expected) do{u64func f=(u64func)dlsym(h,name);assert(f&&f(x)==(uint64_t)(expected));cases++;}while(0)
 CHECK32("add32",a+4095u);CHECK32("sub32",a-4095u);CHECK32("mul32",a*0x80000000u);CHECK64("mul64",x*0x8000000000000000ULL);CHECK64("add64",x+1ULL);CHECK64("sub64",x-1ULL);CHECK32("fallback_add",a+4096u);CHECK32("fallback_mul",a*3u);CHECK32("guarded_add",a<1000?a+4095u:a);CHECK64("guarded_sub",x>=4095?x-4095:x);binfunc f=(binfunc)dlsym(h,"fallback_dyn");assert(f&&f(a,b)==a*b);cases++;s32func g=(s32func)dlsym(h,"fallback_signed");assert(g&&g(signed_bits(a))==signed_bits(a+1u));cases++;
}
int main(int argc,char**argv){assert(argc==3);void *a=dlopen(argv[1],RTLD_NOW),*b=dlopen(argv[2],RTLD_NOW);assert(a&&b);uint64_t x=0x1234abcdefULL;for(unsigned i=0;i<65536;i++){x=x*6364136223846793005ULL+1442695040888963407ULL;verify(a,x,(uint32_t)(x>>32));verify(b,x,(uint32_t)(x>>32));}uint64_t edge[]={0,1,999,1000,4094,4095,4096,UINT32_MAX,UINT32_MAX-4094,0x80000000,0x7fffffff,UINT64_MAX,UINT64_MAX-4094,0x8000000000000000ULL,0x7fffffffffffffffULL};for(unsigned i=0;i<sizeof(edge)/sizeof(edge[0]);i++){verify(a,edge[i],UINT32_MAX);verify(b,edge[i],UINT32_MAX);}printf("%llu independent native oracle checks\n",(unsigned long long)cases);}
