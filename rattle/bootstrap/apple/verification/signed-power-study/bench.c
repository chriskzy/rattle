// SPDX-License-Identifier: LicenseRef-MITNC-1.0

#include <dlfcn.h>
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <assert.h>
#include <time.h>
static const char *names[]={"div8_i32","rem8_i32","div8_i64","rem8_i64"};
static uint64_t tick(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return t.tv_sec*1000000000ULL+t.tv_nsec;}
static uint64_t call(void *fn,int k,uint64_t x){ return k<2?(uint64_t)(int64_t)((int32_t(*)(int32_t))fn)((int32_t)x):(uint64_t)((int64_t(*)(int64_t))fn)((int64_t)x);}
static uint64_t truth(int k,uint64_t x){switch(k){case 0:return (uint64_t)(int64_t)((int32_t)x/8);case 1:return (uint64_t)(int64_t)((int32_t)x%8);case 2:return (uint64_t)((int64_t)x/8);default:return (uint64_t)((int64_t)x%8);}}
int main(int argc,char **argv){
 assert(argc>=5&&argc<=8);int k=atoi(argv[1]),n=argc-2; void *fn[6];
 for(int a=0;a<n;a++){void *h=dlopen(argv[a+2],RTLD_NOW|RTLD_LOCAL);assert(h);fn[a]=dlsym(h,names[k]);assert(fn[a]);}
 uint64_t x=17;
 for(int i=0;i<262144;i++){x=x*6364136223846793005ULL+1;for(int a=0;a<n;a++)assert(call(fn[a],k,x)==truth(k,x));}
 uint64_t edge[]={0,1,2,7,8,9,15,16,17,0x7fffffff,0x80000000,0x80000001,0xffffffff,0x7fffffffffffffffULL,0x8000000000000000ULL,0x8000000000000001ULL,~0ULL};
 for(unsigned i=0;i<sizeof(edge)/sizeof(*edge);i++)for(int offset=-16;offset<=16;offset++)for(int a=0;a<n;a++)assert(call(fn[a],k,edge[i]+(uint64_t)offset)==truth(k,edge[i]+(uint64_t)offset));
 fprintf(stderr,"%s %d oracle checks passed\n",names[k],n*(262144+17*33));
 for(int r=0;r<40;r++){
  uint64_t result=0;
  for(int j=0;j<n;j++){int a=(r+j)%n;uint64_t x=17+r,sum=0,t=tick();
   for(int i=0;i<1000000;i++){x=x*6364136223846793005ULL+1;uint64_t q=call(fn[a],k,x);sum+=q;
#ifdef DEPENDENT
   x^=q;
#endif
   }
   uint64_t ns=tick()-t;
   if(j==0)result=sum;else assert(sum==result);
   if(r>=10)printf("%s,%d,%d,%llu\n",names[k],r,a,(unsigned long long)ns);
  }
 }
}
