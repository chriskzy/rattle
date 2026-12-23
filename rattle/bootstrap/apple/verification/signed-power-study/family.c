// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <stdint.h>
#include <stdio.h>
#include <assert.h>
#include "family-c.inc"
int main(void){
 uint64_t x=0;
 for(int i=0;i<262144;i++){x=x*6364136223846793005ULL+1;check(x);}
 uint64_t edge[]={0,1,2,7,8,9,15,16,17,0x7fffffff,0x80000000,0x80000001,0xffffffff,0x7fffffffffffffffULL,0x8000000000000000ULL,0x8000000000000001ULL,~0ULL};
 for(unsigned j=0;j<sizeof(edge)/sizeof(*edge);j++)for(int i=-16;i<=16;i++)check(edge[j]+(uint64_t)i);
 puts("16813120 family oracle checks passed");
}
