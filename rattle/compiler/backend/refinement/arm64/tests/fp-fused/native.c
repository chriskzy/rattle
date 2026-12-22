// SPDX-License-Identifier: Apache-2.0
#include <stdint.h>
#include <stdio.h>
#include <assert.h>
#include <string.h>
extern float rattle_fused_s(float,float,float),rust_fused_s(float,float,float);
extern double rattle_fused_d(double,double,double),rust_fused_d(double,double,double);
static uint64_t fpsr(void){uint64_t x;asm volatile("mrs %0,fpsr":"=r"(x));return x;}
static uint64_t fpcr(void){uint64_t x;asm volatile("mrs %0,fpcr":"=r"(x));return x;}
static void set_fpsr(uint64_t x){asm volatile("msr fpsr,%0"::"r"(x):"memory");}
static void set_fpcr(uint64_t x){asm volatile("msr fpcr,%0"::"r"(x):"memory");}
typedef struct {uint64_t width,a,b,c,bits,flags;} sample;
int main(int argc,char**argv){
    assert(argc==2);FILE*f=fopen(argv[1],"rb");assert(f);
    uint64_t saved=fpcr(),status=fpsr();set_fpcr(0);
    unsigned count=0;sample s;
    while(fread(&s,sizeof s,1,f)==1){
        uint64_t got[2],sr[2],seed=count%32;
        if(s.width==32){
            uint32_t a=(uint32_t)s.a,b=(uint32_t)s.b,c=(uint32_t)s.c,y;float x,k,t,z;memcpy(&x,&a,4);memcpy(&k,&b,4);memcpy(&t,&c,4);
            set_fpsr(seed);z=rattle_fused_s(x,k,t);memcpy(&y,&z,4);got[0]=y;sr[0]=fpsr();
            set_fpsr(seed);z=rust_fused_s(x,k,t);memcpy(&y,&z,4);got[1]=y;sr[1]=fpsr();
        }else{
            double x,k,t,z;memcpy(&x,&s.a,8);memcpy(&k,&s.b,8);memcpy(&t,&s.c,8);
            set_fpsr(seed);z=rattle_fused_d(x,k,t);memcpy(&got[0],&z,8);sr[0]=fpsr();
            set_fpsr(seed);z=rust_fused_d(x,k,t);memcpy(&got[1],&z,8);sr[1]=fpsr();
        }
        for(unsigned i=0;i<2;i++)if(got[i]!=s.bits || sr[i]!=(seed|s.flags)){
            fprintf(stderr,"variant=%u width=%llu raw=%016llx got %016llx/%llx want %016llx/%llx\n",i,s.width,s.a,got[i],sr[i],s.bits,seed|s.flags);return 1;
        }
        count++;
    }
    assert(feof(f));fclose(f);
    set_fpcr(1ull<<25);uint32_t payload=0xffc01234,got;float x,z;memcpy(&x,&payload,4);z=rattle_fused_s(x,1.0f,1.0f);memcpy(&got,&z,4);assert(got==0x7fc00000);
    set_fpcr(saved);set_fpsr(status);
    printf("%u native exact output + cumulative FPSR comparisons passed.\n",count*2);return 0;
}
