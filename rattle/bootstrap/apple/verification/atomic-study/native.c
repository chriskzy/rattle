#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <pthread.h>
#include <stdatomic.h>
#include <sched.h>
#include <string.h>
#define DECL(bits) uint64_t load##bits(void*); void store##bits(void*,uint64_t); uint64_t cas##bits(void*,uint64_t,uint64_t); uint64_t add##bits(void*,uint64_t); uint64_t swap##bits(void*,uint64_t);
DECL(8) DECL(16) DECL(32) DECL(64)
uint64_t state=0x6a09e667f3bcc909ULL;
static uint64_t rnd(void){state^=state<<13;state^=state>>7;state^=state<<17;return state;}
#define TEST(bits) do { \
  uint64_t mask=UINT64_MAX>>(64-bits); \
  _Alignas(16) unsigned char storage[32]; \
  for(unsigned i=0;i<20000;i++){ \
    memset(storage,0xA5,sizeof(storage)); void *v=storage+16; \
    uint64_t a=rnd()&mask,b=rnd()&mask, c=rnd()&mask;\
    store##bits(v,a);assert(load##bits(v)==a); \
    assert(cas##bits(v,(a+1)&mask,b)==a);assert(load##bits(v)==a); \
    assert(cas##bits(v,a,b)==a);assert(load##bits(v)==b); \
    assert(add##bits(v,c)==b);assert(load##bits(v)==((b+c)&mask)); \
    assert(swap##bits(v,a)==((b+c)&mask));assert(load##bits(v)==a); \
    for(unsigned j=0;j<sizeof(storage);j++) if(j<16||j>=16+bits/8) assert(storage[j]==0xA5); \
  } \
} while(0)
enum {N=20000,THREADS=4};
static _Alignas(8) uint64_t counter;
static _Alignas(8) uint64_t cas_counter;
static _Alignas(8) uint64_t flag;
static _Atomic uint64_t payload;
void *increment(void *unused){
  for(unsigned i=0;i<N;i++){
    add64(&counter,1);
    uint64_t seen=load64(&cas_counter);
    for(;;){uint64_t old=cas64(&cas_counter,seen,seen+1);if(old==seen)break;seen=old;}
  }return NULL;
}
void *sender(void *unused){
  for(uint64_t i=1;i<=N;i++){
    while(load64(&flag)!=0)sched_yield();
    atomic_store_explicit(&payload,i,memory_order_relaxed);
    store64(&flag,i);
  }
  return NULL;
}
void *receiver(void *unused){
  for(uint64_t i=1;i<=N;i++){
    while(load64(&flag)!=i)sched_yield();
    assert(atomic_load_explicit(&payload,memory_order_relaxed)==i);
    store64(&flag,0);
  }return NULL;
}
int main(void){
 TEST(8);TEST(16);TEST(32);TEST(64);
 pthread_t t[THREADS];
 for(int i=0;i<THREADS;i++)assert(!pthread_create(t+i,NULL,increment,NULL));
 for(int i=0;i<THREADS;i++)assert(!pthread_join(t[i],NULL));
 assert(load64(&counter)==N*THREADS);assert(load64(&cas_counter)==N*THREADS);
 assert(!pthread_create(t,NULL,sender,NULL));
 assert(!pthread_create(t+1,NULL,receiver,NULL));
 assert(!pthread_join(t[0],NULL));assert(!pthread_join(t[1],NULL));assert(load64(&flag)==0);
 printf("80,000 serial fixtures; 80,000 fetch-add increments; 80,000 CAS increments; 20,000 release/acquire handoffs; all pass\n");
}
