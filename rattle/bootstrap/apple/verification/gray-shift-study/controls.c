/* SPDX-License-Identifier: LicenseRef-MITNC-1.0 */
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
extern uint32_t x32l(uint32_t,uint32_t),x32r(uint32_t,uint32_t);
extern uint64_t x64l(uint64_t,uint64_t),x64r(uint64_t,uint64_t),live(uint64_t,uint64_t);
int main(void){uint64_t a=7,b=~0ULL;for(unsigned i=0;i<524288;i++){
a=a*6364136223846793005ULL+1;b=b*1442695040888963407ULL+1;
assert(x32l(a,b)==((uint32_t)a^((uint32_t)b<<7)));
assert(x32r(a,b)==((uint32_t)a^((uint32_t)b>>19)));
assert(x64l(a,b)==(a^(b<<35)));assert(x64r(a,b)==(a^(b>>47)));
assert(live(a,b)==((a^(b>>17))+(b>>17)));
}puts("2621440 exact shifted XOR and liveness checks");}
