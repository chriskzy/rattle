// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <stdint.h>
#include <stdio.h>
#include <assert.h>
uint32_t reuse(uint32_t),invariant(uint32_t),branch_const(uint32_t),no_leak(uint32_t);uint64_t direct_return(void);
int main(void){uint32_t x=0;unsigned checks=0;for(unsigned i=0;i<65536;i++){x=x*1664525u+1013904223u;assert(reuse(x)==(x+17u)*17u-17u);assert(invariant(x)==x*243u);assert(branch_const(x)==x*(x<7?8u:16u));assert(no_leak(x)==x+9u);assert(direct_return()==2048u);checks+=5;}for(x=0;x<10;x++){assert(branch_const(x)==x*(x<7?8u:16u));checks++;}printf("%u native literal lifetime checks\n",checks);}
