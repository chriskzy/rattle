// SPDX-License-Identifier: Apache-2.0
#define _GNU_SOURCE
#include <errno.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>
enum { N=128, HUGE=2*1024*1024 };
static size_t page;
static void die(const char*s){perror(s);exit(1);}
static void ck(bool b,const char *s){if(!b){fprintf(stderr,"%s\n",s);exit(2);}}
static void *mm(void *hint,size_t n,int prot,int other){
    void *p=mmap(hint,n,prot,MAP_PRIVATE|MAP_ANONYMOUS|other,-1,0);
    if(p==MAP_FAILED)die("mmap");
    return p;
}
static void adv(void *p,size_t n,int a){if(madvise(p,n,a))die("madvise");}
static void unmap(void *p,size_t n){if(munmap(p,n))die("munmap");}
static uint64_t now(void){struct timespec t;if(clock_gettime(CLOCK_MONOTONIC_RAW,&t))die("clock");return(uint64_t)t.tv_sec*1000000000+t.tv_nsec;}
struct slot {unsigned char *addr;size_t bytes;bool live;};
struct stats {unsigned map,smaps,huge,nohuge; unsigned long rss,anon_huge;};
static unsigned collect(FILE *f, uintptr_t lo, uintptr_t hi, struct stats *s) {
    char line[1024];
    bool selected=false; unsigned count=0;
    while(fgets(line,sizeof line,f)){unsigned long a,b,x;
        if(sscanf(line,"%lx-%lx",&a,&b)==2){
            selected=(a<hi&&b>lo);
            if(selected)count++;
        }else if(s&&selected){
            if(sscanf(line,"Rss: %lu kB",&x)==1)s->rss+=x;
            if(sscanf(line,"AnonHugePages: %lu kB",&x)==1)s->anon_huge+=x;
            if(!strncmp(line,"VmFlags:",8)){
                if(strstr(line," hg "))s->huge++;
                if(strstr(line," nh "))s->nohuge++;
            }
        }
    }
    return count;
}
static struct stats read_stats(void *ptr,size_t n) {
    struct stats s={0};
    uintptr_t lo=(uintptr_t)ptr,hi=lo+n;
    FILE *f=fopen("/proc/self/maps","r");if(!f)die("maps");
    s.map=collect(f,lo,hi,NULL);fclose(f);
    f=fopen("/proc/self/smaps","r");if(!f)die("smaps");
    s.smaps=collect(f,lo,hi,&s);fclose(f);
    ck(s.map==s.smaps,"maps and smaps VMA counts disagree");
    return s;
}
static bool release_slot(struct slot slots[N],size_t i,unsigned char *owner) {
    if(i>=N||!slots[i].live||slots[i].addr!=owner)return false;
    adv(slots[i].addr,slots[i].bytes,MADV_DONTNEED);
    slots[i].live=false;
    return true;
}
static unsigned char guard(size_t i){return (unsigned char)(i+1);}
static void test_mode(int mode, bool eager){
    const char *name[]={"alternating","uniform_default","uniform_nohuge","one_arena_nohuge"};
    const size_t span=N*(size_t)HUGE+(N/2)*page;
    unsigned char *reservation=mm(NULL,span+2*page+HUGE,PROT_NONE,0);
    // Keep PROT_NONE guard ranges around the test address span, aligned to 2 MiB.
    unsigned char *start=(unsigned char*)(((uintptr_t)(reservation+page)+HUGE-1)&~(uintptr_t)(HUGE-1));
    struct slot s[N]={0};
    size_t off=0;
    uint64_t t=now();
    if(mode==3) {
        ck(mm(start,span,PROT_READ|PROT_WRITE,MAP_FIXED)==start,"wrong fixed address");
        adv(start,span,MADV_NOHUGEPAGE);
    }
    for(size_t i=0;i<N;i++){
        size_t bytes=HUGE+((i&1)?page:0);
        unsigned char *want=start+off;
        s[i]=(struct slot){want,bytes,true};
        if(mode!=3){
            ck(mm(want,bytes,PROT_READ|PROT_WRITE,MAP_FIXED)==want,"wrong fixed slot");
            if(mode==0)adv(want,bytes,(i&1)?MADV_NOHUGEPAGE:MADV_HUGEPAGE);
            else if(mode==2)adv(want,bytes,MADV_NOHUGEPAGE);
        }
        ck((uintptr_t)want%64==0&&(uintptr_t)want%page==0,"misaligned slot");
        if(i)ck(want==s[i-1].addr+s[i-1].bytes,"overlap or hole");
        if(eager){want[0]=guard(i);want[bytes-1]=(unsigned char)~guard(i);}
        off+=bytes;
    }
    ck(off==span,"wrong span");
    uint64_t setup=now()-t;
    // Touch only two base pages per allocation; no 64 GiB physical memory stress.
    for(size_t i=0;i<N;i++) {s[i].addr[0]=guard(i);s[i].addr[s[i].bytes-1]=(unsigned char)~guard(i);}
    const struct stats st=read_stats(start,span);
    ck(st.map>0,"missing mappings");
    for(size_t i=0;i<N;i++)ck(s[i].addr[0]==guard(i)&&s[i].addr[s[i].bytes-1]==(unsigned char)~guard(i),"cross-slot corruption");
    for(size_t i=0;i<N;i+=2){
        ck(!release_slot(s,i,s[i].addr+1),"interior pointer accepted");
        ck(!release_slot(s,i,s[(i+1)%N].addr),"different slot accepted");
        ck(release_slot(s,i,s[i].addr),"good release rejected");
        ck(!release_slot(s,i,s[i].addr),"double release accepted");
    }
    ck(!release_slot(s,N,start),"out-of-range slot accepted");
    for(size_t i=0;i<N;i++){
        unsigned char expect=(i&1)?guard(i):0;
        unsigned char tail=(i&1)?(unsigned char)~guard(i):0;
        ck(s[i].addr[0]==expect&&s[i].addr[s[i].bytes-1]==tail,"release affected neighbor or retained stale data");
    }
    unmap(reservation,span+2*page+HUGE);
    const struct stats after=read_stats(start,span);
    ck(!after.map,"arena teardown leaked VMAs");
    errno=0;
    unsigned char resident;
    ck(mincore(start,page,&resident)==-1&&errno==ENOMEM,"released arena still accessible");
    printf("%s,%zu,%u,%u,%u,%u,%lu,%lu,%.3f,%u\n",name[mode],span,st.map,st.smaps,st.huge,st.nohuge,st.rss,st.anon_huge,setup/1000.0,after.map);
}
int main(int argc,char **argv) {
    int rounds=argc>1?atoi(argv[1]):9;
    long pg=sysconf(_SC_PAGESIZE);ck(pg==4096,"experiment assumes 4 KiB pages");page=(size_t)pg;
    puts("mode,virtual_bytes,maps_vmas,smaps_vmas,huge_advice_vmas,nohuge_advice_vmas,rss_kib,anon_huge_kib,setup_us,vmas_after_teardown");
    for(int i=0;i<rounds;i++)for(int j=0;j<4;j++)test_mode((i+j)%4, argc>2 && !strcmp(argv[2],"eager"));
}
