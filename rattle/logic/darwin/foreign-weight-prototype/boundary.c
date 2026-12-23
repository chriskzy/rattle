/* SPDX-License-Identifier: Apache-2.0 */
#define _DARWIN_C_SOURCE
#include <sys/mman.h>
#include <sys/stat.h>
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <errno.h>
#include <inttypes.h>
#include <limits.h>

extern int foreign_sum(const uint8_t*,size_t,uint32_t*,int);
typedef struct {const uint8_t *base; size_t length; uint64_t generation; unsigned releases;} State;
static int opened_snapshot(State *s,int fd,size_t size,off_t off){
    struct stat st;
    long pages=sysconf(_SC_PAGESIZE);
    if(s->base || s->generation==UINT64_MAX || pages<=0 || off<0 ||
       off%pages || size==0 || fstat(fd,&st) || !S_ISREG(st.st_mode) ||
       st.st_size<off || size>(uintmax_t)(st.st_size-off))return 0;
    int mode=fcntl(fd,F_GETFL);
    if(mode<0||(mode&O_ACCMODE)!=O_RDONLY)return 0;
    void *addr=mmap(NULL,size,PROT_READ,MAP_PRIVATE,fd,off);
    if(addr==MAP_FAILED)return 0;
    s->base=addr;s->length=size;s->generation++;
    return 1;
}
static int overlap(uintptr_t a,size_t n,uintptr_t b,size_t m){
    return a<=b ? b-a<n : a-b<m;
}
/* C ABI caller supplies a real writable, 4-byte aligned output object;
   checking address ranges cannot establish the ownership of arbitrary pointers. */
static int dispatch(State const *s,uint64_t token,size_t off,size_t n,
                    void *output,size_t bytes,int refuse){
    if(!s->base||token!=s->generation||n==0||n>64||off>s->length||n>s->length-off||
       !output||bytes!=sizeof(uint32_t)||(uintptr_t)output % _Alignof(uint32_t) ||
       overlap((uintptr_t)s->base,s->length,(uintptr_t)output,bytes))return 0;
    uint32_t stage=0;
    if(foreign_sum(s->base+off,n,&stage,refuse))return 0;
    memcpy(output,&stage,sizeof stage);
    return 1;
}
static int release_mapping(State *s,uint64_t token){
    if(!s->base||token!=s->generation||s->releases==UINT_MAX)return 0;
    if(munmap((void*)s->base,s->length))return 0;
    s->base=NULL; s->length=0; s->releases++;
    return 1;
}
#define REQUIRE(x) do {if(!(x)){fprintf(stderr,"FAIL line %d errno %d\n",__LINE__,errno);return 1;}} while(0)
int main(void){
    char temporary[]="/tmp/rattle-immutable-fixture.XXXXXX";
    const long page=sysconf(_SC_PAGESIZE);
    REQUIRE(page>=4096);
    int writer=mkstemp(temporary);
    REQUIRE(writer>=0);
    uint8_t input[128];
    for(unsigned k=0;k<sizeof input;k++)input[k]=(uint8_t)(k+17);
    REQUIRE(pwrite(writer,input,sizeof input,page)==sizeof input);
    int reader=open(temporary,O_RDONLY);
    REQUIRE(reader>=0 && unlink(temporary)==0 && close(writer)==0);
    /* No name and no writer survives. The reader never goes to foreign code.
       For a real named input, inode or fd identity alone does NOT pin contents. */
    State s={0};
    REQUIRE(!opened_snapshot(&s,reader,0,page) && !s.base && !s.generation);
    REQUIRE(!opened_snapshot(&s,reader,sizeof input,page+1) && !s.base);
    REQUIRE(!opened_snapshot(&s,reader,sizeof input+1,page) && !s.base);
    REQUIRE(opened_snapshot(&s,reader,sizeof input,page) && s.generation==1);
    REQUIRE(!opened_snapshot(&s,reader,sizeof input,page) && s.generation==1);
    REQUIRE(0==memcmp(input,s.base,sizeof input));
    unsigned trials=0, accepted=0;
    for(unsigned token=0;token<3;token++)for(size_t off=0;off<=130;off++)for(size_t n=0;n<=66;n++)for(int refuse=0;refuse<2;refuse++){
        uint32_t dest=0xfeedbeef;
        int actual=dispatch(&s,token,off,n,&dest,4,refuse);
        int want=(token==1 && n>0 && n<=64 && off+n<=sizeof input && !refuse);
        REQUIRE(actual==want);
        if(want){uint32_t sum=0; for(size_t k=0;k<n;k++)sum+=input[off+k]; REQUIRE(dest==sum);accepted++;}
        else REQUIRE(dest==0xfeedbeef);
        trials++;
    }
    REQUIRE(!dispatch(&s,1,0,1,(void*)s.base,4,0));
    uint32_t dest=0xfeedbeef;
    REQUIRE(!dispatch(&s,1,0,1,&dest,3,0) && dest==0xfeedbeef);
    REQUIRE(!release_mapping(&s,2) && s.base && !s.releases);
    REQUIRE(release_mapping(&s,1) && !s.base && s.releases==1);
    REQUIRE(!release_mapping(&s,1) && s.releases==1);
    REQUIRE(opened_snapshot(&s,reader,sizeof input,page) && s.generation==2);
    REQUIRE(!dispatch(&s,1,0,1,&dest,4,0) && dest==0xfeedbeef);
    REQUIRE(dispatch(&s,2,0,1,&dest,4,0)&&dest==input[0]);
    REQUIRE(release_mapping(&s,2) && s.releases==2 && close(reader)==0);
    printf("PASS %u boundary cases, %u valid; output sentinel, alias, stale token and single revocation checked; page %ld\n",trials,accepted,page);
    return 0;
}
