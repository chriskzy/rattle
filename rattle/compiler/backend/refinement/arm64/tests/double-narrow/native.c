// SPDX-License-Identifier: Apache-2.0
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <string.h>
extern float rattle_narrow(double),rust_narrow(double);
static uint64_t fpsr(void){uint64_t x;asm volatile("mrs %0,fpsr":"=r"(x));return x;}
static uint64_t fpcr(void){uint64_t x;asm volatile("mrs %0,fpcr":"=r"(x));return x;}
static void set_fpsr(uint64_t x){asm volatile("msr fpsr,%0"::"r"(x):"memory");}
static void set_fpcr(uint64_t x){asm volatile("msr fpcr,%0"::"r"(x):"memory");}
typedef struct {uint64_t raw,bits,flags;} sample;
int main(int argc,char**argv){
    assert(argc==2);FILE*f=fopen(argv[1],"rb");assert(f);
    uint64_t saved=fpcr(),status=fpsr(); set_fpcr(0);
    unsigned count=0;sample s;
    while(fread(&s,sizeof s,1,f)==1){
        double x;float y;uint32_t got;uint64_t seed=count%32;memcpy(&x,&s.raw,8);
        set_fpsr(seed);y=rattle_narrow(x);memcpy(&got,&y,4);
        if(got!=s.bits || fpsr()!=(seed|s.flags)){fprintf(stderr,"rattle %016llx: %08x/%llx want %08llx/%llx\n",s.raw,got,fpsr(),s.bits,seed|s.flags);return 1;}
        set_fpsr(seed);y=rust_narrow(x);memcpy(&got,&y,4);
        if(got!=s.bits || fpsr()!=(seed|s.flags)){fprintf(stderr,"rust %016llx: %08x/%llx want %08llx/%llx\n",s.raw,got,fpsr(),s.bits,seed|s.flags);return 1;}
        count++;
    }
    assert(feof(f));fclose(f);
    set_fpcr(1ull<<25);uint64_t payload=0xfff80000deadbeef;double d;memcpy(&d,&payload,8);float y=rattle_narrow(d);uint32_t got;memcpy(&got,&y,4);assert(got==0x7fc00000);
    set_fpcr(saved);set_fpsr(status);
    printf("%u real output + cumulative FPSR comparisons passed.\n",count*2);
    return 0;
}
