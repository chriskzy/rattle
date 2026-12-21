/* SPDX-License-Identifier: Apache-2.0 */
/* Native Arm FP16-input/FP32-accumulate control, not Rattle codegen. */
#include <arm_neon.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef void (*kernel)(const float16_t *,const float16_t *,float *,size_t,size_t,size_t);
static void oracle(const float16_t *a,const float16_t *b,float *c,size_t m,size_t k,size_t n){
 for(size_t i=0;i<m;i++)for(size_t j=0;j<n;j++){
  float s=0;for(size_t l=0;l<k;l++) s+=(float)a[i*k+l]*(float)b[l*n+j];c[i*n+j]=s;
 }
}
static void widen(const float16_t *a,const float16_t *b,float *c,size_t m,size_t k,size_t n){
 for(size_t i=0;i<m;i++){
  size_t j=0;
  for(;n-j>=8;j+=8){
   float32x4_t x=vdupq_n_f32(0),y=x;
   for(size_t l=0;l<k;l++){
    float16x8_t q=vld1q_f16(b+l*n+j);
    float p=(float)a[i*k+l];
    x=vfmaq_n_f32(x,vcvt_f32_f16(vget_low_f16(q)),p);
    y=vfmaq_n_f32(y,vcvt_high_f32_f16(q),p);
   }
   vst1q_f32(c+i*n+j,x);vst1q_f32(c+i*n+j+4,y);
  }
  for(;j<n;j++){
   float s=0;for(size_t l=0;l<k;l++)s+=(float)a[i*k+l]*(float)b[l*n+j];c[i*n+j]=s;
  }
 }
}
static void half_fma(const float16_t *a,const float16_t *b,float *c,size_t m,size_t k,size_t n){
 for(size_t i=0;i<m;i++){
  size_t j=0;
  for(;n-j>=8;j+=8){
   float32x4_t x=vdupq_n_f32(0),y=x;
   for(size_t l=0;l<k;l++){
    float16x8_t q=vld1q_f16(b+l*n+j),p=vdupq_n_f16(a[i*k+l]);
    x=vfmlalq_low_f16(x,p,q);y=vfmlalq_high_f16(y,p,q);
   }
   vst1q_f32(c+i*n+j,x);vst1q_f32(c+i*n+j+4,y);
  }
  for(;j<n;j++){
   float s=0;for(size_t l=0;l<k;l++)s+=(float)a[i*k+l]*(float)b[l*n+j];c[i*n+j]=s;
  }
 }
}
static void tile4(const float16_t *a,const float16_t *b,float *c,size_t m,size_t k,size_t n){
 size_t i=0;
 for(;m-i>=4;i+=4) {
  size_t j=0;
  for(;n-j>=8;j+=8){
   float32x4_t x0=vdupq_n_f32(0),y0=x0,x1=x0,y1=x0,x2=x0,y2=x0,x3=x0,y3=x0;
   for(size_t l=0;l<k;l++){
    float16x8_t q=vld1q_f16(b+l*n+j);
    float16x8_t p0=vdupq_n_f16(a[(i+0)*k+l]),p1=vdupq_n_f16(a[(i+1)*k+l]);
    float16x8_t p2=vdupq_n_f16(a[(i+2)*k+l]),p3=vdupq_n_f16(a[(i+3)*k+l]);
    x0=vfmlalq_low_f16(x0,p0,q);y0=vfmlalq_high_f16(y0,p0,q);
    x1=vfmlalq_low_f16(x1,p1,q);y1=vfmlalq_high_f16(y1,p1,q);
    x2=vfmlalq_low_f16(x2,p2,q);y2=vfmlalq_high_f16(y2,p2,q);
    x3=vfmlalq_low_f16(x3,p3,q);y3=vfmlalq_high_f16(y3,p3,q);
   }
   vst1q_f32(c+(i+0)*n+j,x0);vst1q_f32(c+(i+0)*n+j+4,y0);
   vst1q_f32(c+(i+1)*n+j,x1);vst1q_f32(c+(i+1)*n+j+4,y1);
   vst1q_f32(c+(i+2)*n+j,x2);vst1q_f32(c+(i+2)*n+j+4,y2);
   vst1q_f32(c+(i+3)*n+j,x3);vst1q_f32(c+(i+3)*n+j+4,y3);
  }
  for(;j<n;j++)for(size_t row=i;row<i+4;row++){
   float sum=0;for(size_t l=0;l<k;l++)sum+=(float)a[row*k+l]*(float)b[l*n+j];c[row*n+j]=sum;
  }
 }
 if(i<m)half_fma(a+i*k,b,c+i*n,m-i,k,n);
}
static void tile_widen(const float16_t *a,const float16_t *b,float *c,size_t m,size_t k,size_t n){
 size_t i=0;
 for(;m-i>=4;i+=4) {
  size_t j=0;
  for(;n-j>=8;j+=8){
   float32x4_t x0=vdupq_n_f32(0),y0=x0,x1=x0,y1=x0,x2=x0,y2=x0,x3=x0,y3=x0;
   for(size_t l=0;l<k;l++){
    float16x8_t q=vld1q_f16(b+l*n+j);
    float32x4_t low=vcvt_f32_f16(vget_low_f16(q)),high=vcvt_high_f32_f16(q);
    float p0=(float)a[(i+0)*k+l],p1=(float)a[(i+1)*k+l];
    float p2=(float)a[(i+2)*k+l],p3=(float)a[(i+3)*k+l];
    x0=vfmaq_n_f32(x0,low,p0);y0=vfmaq_n_f32(y0,high,p0);
    x1=vfmaq_n_f32(x1,low,p1);y1=vfmaq_n_f32(y1,high,p1);
    x2=vfmaq_n_f32(x2,low,p2);y2=vfmaq_n_f32(y2,high,p2);
    x3=vfmaq_n_f32(x3,low,p3);y3=vfmaq_n_f32(y3,high,p3);
   }
   vst1q_f32(c+(i+0)*n+j,x0);vst1q_f32(c+(i+0)*n+j+4,y0);
   vst1q_f32(c+(i+1)*n+j,x1);vst1q_f32(c+(i+1)*n+j+4,y1);
   vst1q_f32(c+(i+2)*n+j,x2);vst1q_f32(c+(i+2)*n+j+4,y2);
   vst1q_f32(c+(i+3)*n+j,x3);vst1q_f32(c+(i+3)*n+j+4,y3);
  }
  for(;j<n;j++)for(size_t row=i;row<i+4;row++){
   float sum=0;for(size_t l=0;l<k;l++)sum+=(float)a[row*k+l]*(float)b[l*n+j];c[row*n+j]=sum;
  }
 }
 if(i<m)widen(a+i*k,b,c+i*n,m-i,k,n);
}
static uint32_t rng=42;
static float16_t sample(void){
 if(!(rng&31)) rng^=0x28173371u;
 rng^=rng<<13;rng^=rng>>17;rng^=rng<<5;
 uint16_t u=(uint16_t)rng;
 if((u&0x7c00)==0x7c00)u^=0x0400;
 float16_t f;memcpy(&f,&u,sizeof f);return f;
}
static double now(void){
 struct timespec t;if(clock_gettime(CLOCK_MONOTONIC,&t))abort();return t.tv_sec*1000.0+t.tv_nsec*1e-6;
}
static size_t verify(void) {
 float16_t a[7*41],b[41*27];float x[7*27],y[7*27],z[7*27],u[7*27],v[7*27];
 size_t count=0;
 for(size_t m=1;m<=7;m++)for(size_t k=0;k<=41;k++)for(size_t n=1;n<=27;n++){
  for(size_t i=0;i<m*k;i++)a[i]=sample();
  for(size_t i=0;i<k*n;i++)b[i]=sample();
  oracle(a,b,x,m,k,n);widen(a,b,y,m,k,n);half_fma(a,b,z,m,k,n);tile4(a,b,u,m,k,n);tile_widen(a,b,v,m,k,n);
  if(memcmp(x,y,m*n*sizeof(float))||memcmp(x,z,m*n*sizeof(float))||memcmp(x,u,m*n*sizeof(float))||memcmp(x,v,m*n*sizeof(float))) {
   fprintf(stderr,"mismatch %zu,%zu,%zu\n",m,k,n);exit(3);
  }
  count+=4*m*n;
 }
 const float16_t special[]={0.0f,-0.0f,INFINITY,-INFINITY,NAN,0x1p-24f,65504.0f};
 for(size_t i=0;i<sizeof special/sizeof *special;i++)
  for(size_t j=0;j<sizeof special/sizeof *special;j++){
   for(size_t p=0;p<4;p++)a[p]=special[i];
   for(size_t p=0;p<9;p++)b[p]=special[j];
   oracle(a,b,x,4,1,9);widen(a,b,y,4,1,9);half_fma(a,b,z,4,1,9);tile4(a,b,u,4,1,9);tile_widen(a,b,v,4,1,9);
   const float *variants[]={y,z,u,v};
   for(size_t j=0;j<4;j++)for(size_t p=0;p<36;p++){
    const float *got=variants[j]+p;
    if(!(isnan(x[p])?isnan(*got):!memcmp(x+p,got,sizeof(float))))exit(4);
   }
  }
 return count;
}
static void test(size_t m,size_t k,size_t n,int rounds){
 const kernel fs[]={widen,half_fma,tile4,tile_widen};
 float16_t *a=malloc(m*k*sizeof(*a)),*b=malloc(k*n*sizeof(*b));float *c=malloc(m*n*sizeof(*c));
 if(!a||!b||!c)exit(2);
 for(size_t i=0;i<m*k;i++)a[i]=sample();
 for(size_t i=0;i<k*n;i++)b[i]=sample();
 int reps=100000000/(m*k*n);if(reps<2)reps=2;
 fs[0](a,b,c,m,k,n);fs[1](a,b,c,m,k,n);fs[2](a,b,c,m,k,n);fs[3](a,b,c,m,k,n);
 for(int j=0;j<rounds;j++){
  double t[4];
  for(int z=0;z<4;z++){int p=(j+z)%4;double s=now();
   for(int i=0;i<reps;i++){fs[p](a,b,c,m,k,n);__asm__ volatile(""::"r"(c):"memory");}
   t[p]=(now()-s)*1000/reps;
  }
  printf("%zu,%zu,%zu,%.6f,%.6f,%.6f,%.6f\n",m,k,n,t[0],t[1],t[2],t[3]);
 }
 free(a);free(b);free(c);
}
int main(void){
 fprintf(stderr,"%zu finite bit matches; 7056 exceptional-lane checks (NaN class, not payload)\n",verify());
 puts("m,k,n,convert_fp32_us,native_fp16_fma_us,tiled_fp16_fma_us,tiled_convert_fp32_us");
 test(1,256,128,12);test(16,256,128,12);test(128,256,128,12);return 0;
}
