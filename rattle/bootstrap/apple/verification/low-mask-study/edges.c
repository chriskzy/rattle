#include <assert.h>
#include <stdint.h>
#include <stdio.h>
extern uint32_t zero(uint32_t),full(uint32_t),commuted(uint32_t);
extern uint64_t sparse(uint64_t),dynamic(uint64_t,uint64_t),reused(uint64_t),unrelated(uint64_t);
int main(void){uint64_t x=1,y=~0ULL; for(unsigned i=0;i<131072;i++){
x=x*6364136223846793005ULL+1;y=y*1442695040888963407ULL+1;
assert(zero(x)==0); assert(full(x)==(uint32_t)x); assert(sparse(x)==(x&0x00ff00ff00ff00ffULL));
assert(dynamic(x,y)==(x&y));assert(commuted(x)==(x&0x1fff));assert(reused(x)==((x&0x1ffff)^0x1ffff));assert(unrelated(x)==(x^0x1ffff));
}puts("917504 mask edge/control checks passed");}
