// SPDX-License-Identifier: Apache-2.0
// POSIX/Linux scratch experiment, not Rattle heap measurements.
#define _GNU_SOURCE
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <time.h>
enum { FULL=12441600, N=72, PAGE=4096 };
static const size_t mixed[]={16391, 65549, 262177, 1048593, 4194329, FULL-57, FULL};
static volatile uint64_t sink;
static void die(const char *s){perror(s);exit(1);}
static uint64_t now(void){ struct timespec t; if(clock_gettime(CLOCK_MONOTONIC_RAW,&t))die("clock");return (uint64_t)t.tv_sec*1000000000+t.tv_nsec;}
static unsigned char *fresh(size_t n){
    void *p=mmap(NULL,n,PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS,-1,0);
    if(p==MAP_FAILED)die("mmap");
    return p;
}
static void *resize(void *p,size_t n){void *q=realloc(p,n);if(!q)die("realloc");return q;}
static void discard(void *p,size_t n){if(munmap(p,n))die("munmap");}
static void full_check(const unsigned char *a,const unsigned char *b,size_t n) {
    if(memcmp(a,b,n)) {fputs("content mismatch\n",stderr);exit(2);}
}
static size_t frame_size(int workload,int i){
    return workload?mixed[(i*3+1)%(sizeof mixed/sizeof mixed[0])]:FULL;
}
static uint64_t do_one(int arm,int sem,int workload,int i,unsigned char *src,unsigned char *scratch,
                       int validate,long *faults) {
    const size_t n=frame_size(workload,i);
    const size_t logical = n-17; // 17 bytes of downstream-visible alignment padding.
    const size_t control = i%129;
    struct rusage prev,post;
    if(getrusage(RUSAGE_SELF,&prev))die("rusage");
    uint64_t start=now();
    unsigned char *out;
    if(arm==0)out=fresh(n);
    else if (arm==1)out=scratch;
    else if (arm==2)out=resize(NULL,n);
    else {fputs("invalid arm\n",stderr);exit(1);}
    if(!sem){
        // Every used byte including the padding is deliberately overwritten.
        memcpy(out,src+control,logical);memset(out+logical,0,17);
    }else{
        // A sparse consumer depends on all untouched bytes being zero.
        if(arm!=0)memset(out,0,n);
        for(size_t j=0;j<logical;j+=16*PAGE)out[j]=src[control+j];
    }
    __asm__ volatile ("" :: "r"(out) : "memory");
    sink+=(uint64_t)out[0]+out[logical-1]+out[n-1];
    if(!validate){if(arm==0)discard(out,n);else if(arm==2)free(out);}
    uint64_t stop=now();
    if(getrusage(RUSAGE_SELF,&post))die("rusage");
    *faults=post.ru_minflt-prev.ru_minflt;
    if(validate){
        if(!sem)full_check(out,src+control,logical);
        else for(size_t j=0;j<logical;j++)
            if(out[j]!=(j%(16*PAGE)?0:src[control+j])){fprintf(stderr,"sparse mismatch at %zu\n",j);exit(2);}
        static const unsigned char padding[17]={0};
        full_check(out+logical,padding,17);
        if(arm==0)discard(out,n);else if(arm==2)free(out);
        else memset(out,0xA5,n);   // Forces a stale-data failure on the next check if any required write is omitted.
    }
    return stop-start;
}
static void frames(int sem,int workload,int only) {
    unsigned char *src=resize(NULL,FULL+129),*scratch=only==0||only==2?NULL:resize(NULL,FULL);
    for(size_t j=0;j<FULL+129;j++)src[j]=(unsigned char)((j*73+(j>>7))&255);
    if(scratch)memset(scratch,0xA5,FULL);
    long faults;
    if(only<0) for(int i=0;i<14;i++)for(int arm=0;arm<3;arm++)do_one(arm,sem,workload,i,src,scratch,1,&faults);
    for(int i=0;i<N;i++){
        for(int k=0;k<(only<0?3:1);k++){
            int arm=only<0?(k+i)%3:only;
            uint64_t ns=do_one(arm,sem,workload,i,src,scratch,0,&faults);
            printf("%d,%d,%d,%zu,%llu,%ld\n",sem,workload,arm,frame_size(workload,i),(unsigned long long)ns,faults);
        }
    }
    struct rusage ru;if(getrusage(RUSAGE_SELF,&ru))die("getrusage");
    fprintf(stderr,"maxrss_kib=%ld sink=%llu\n",ru.ru_maxrss,(unsigned long long)sink);
    free(src);free(scratch);
}
static void growth(void){
    unsigned char *src=resize(NULL,FULL);
    for(size_t j=0;j<FULL;j++)src[j]=(unsigned char)((j*73+(j>>7))&255);
    static const size_t steps[]={65537,262179,1048593,4194331,FULL};
    unsigned char *persistent=resize(NULL,FULL);memset(persistent,0xA5,FULL);
    for(int i=0;i<N;i++)for(int k=0;k<3;k++){
        int arm=(i+k)%3;size_t last=0;struct rusage prev,post;
        if(getrusage(RUSAGE_SELF,&prev))die("rusage");
        uint64_t start=now();
        unsigned char *out=arm==2?persistent:arm==1?resize(NULL,FULL):NULL;
        for(size_t j=0;j<sizeof steps/sizeof steps[0];j++){
            size_t next=steps[j];
            if(arm==0)out=resize(out,next);
            memcpy(out+last,src+last,next-last);
            last=next;
        }
        __asm__ volatile ("" :: "r"(out) : "memory");
        sink+=out[i];
        uint64_t stop=now();
        if(getrusage(RUSAGE_SELF,&post))die("rusage");
        full_check(out,src,FULL);
        if(arm!=2)free(out);else memset(out,0xA5,FULL);
        printf("growth,0,%d,%zu,%llu,%ld\n",arm,last,(unsigned long long)(stop-start),post.ru_minflt-prev.ru_minflt);
    }
    struct rusage ru;if(getrusage(RUSAGE_SELF,&ru))die("getrusage");
    fprintf(stderr,"maxrss_kib=%ld sink=%llu\n",ru.ru_maxrss,(unsigned long long)sink);
    free(src);free(persistent);
}
int main(int argc,char **argv){
    if(argc==2&&!strcmp(argv[1],"growth")){growth();return 0;}
    if(argc<3||argc>4){fprintf(stderr,"usage: %s SEM WORKLOAD [ARM] | growth\n",argv[0]);return 1;}
    int sem=atoi(argv[1]),workload=atoi(argv[2]),only=argc==4?atoi(argv[3]):-1;
    if(sem<0||sem>1||workload<0||workload>1||only < -1||only>2)return 1;
    frames(sem,workload,only);return 0;
}
