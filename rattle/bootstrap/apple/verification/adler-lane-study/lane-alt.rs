// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#[unsafe(no_mangle)]
pub extern "C" fn adler_block(mut state:u32,mut a:u32,mut b:u32,mut remaining:u32)->u32{
 while remaining>0 {
  state=state.wrapping_mul(1664525).wrapping_add(1013904223);
  a=a.wrapping_add(state>>24);
  b=b.wrapping_add(a);
  remaining-=1;
 }
 b
}
#[unsafe(no_mangle)]
pub extern "C" fn adler_group(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{
 while n>=4 {
   let x=s.wrapping_mul(0x0019660d).wrapping_add(0x3c6ef35f)>>24;
   let y=s.wrapping_mul(0x17385ca9).wrapping_add(0x47502932)>>24;
   let z=s.wrapping_mul(0xaf490a95).wrapping_add(0xd1ccf6e9)>>24;
   s=s.wrapping_mul(0x0979e791).wrapping_add(0xaaf95334);
   let w=s>>24;
   b=b.wrapping_add(a.wrapping_mul(4)).wrapping_add(4*x+3*y+2*z+w);
   a=a.wrapping_add(x+y+z+w);
   n-=4;
 }
 adler_block(s,a,b,n)
}

use std::arch::aarch64::*;
#[unsafe(no_mangle)]
pub extern "C" fn lanes4(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/4; if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(158984081);let inc=vdupq_n_u32(2868466484);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));
let mut sum0=vdupq_n_u32(0);let mut pre0=vdupq_n_u32(0);
for _ in 0..g {
st0=vmlaq_u32(inc,st0,mul);let x0=vshrq_n_u32::<24>(st0);pre0=vaddq_u32(pre0,sum0);sum0=vaddq_u32(sum0,x0);
}
let mut total=0u32;let mut weighted=0u32;let mut prior=0u32;
total=total.wrapping_add(vaddvq_u32(sum0));prior=prior.wrapping_add(vaddvq_u32(pre0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st0);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(4))).wrapping_add(prior.wrapping_mul(4)).wrapping_add(weighted);adler_block(state,aa,bb,n%4)
}}
#[unsafe(no_mangle)]
pub extern "C" fn lanes8(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/8; if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(3934847009);let inc=vdupq_n_u32(2748932008);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));
let mut sum0=vdupq_n_u32(0);let mut pre0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));
let mut sum1=vdupq_n_u32(0);let mut pre1=vdupq_n_u32(0);
for _ in 0..g {
st0=vmlaq_u32(inc,st0,mul);let x0=vshrq_n_u32::<24>(st0);pre0=vaddq_u32(pre0,sum0);sum0=vaddq_u32(sum0,x0);
st1=vmlaq_u32(inc,st1,mul);let x1=vshrq_n_u32::<24>(st1);pre1=vaddq_u32(pre1,sum1);sum1=vaddq_u32(sum1,x1);
}
let mut total=0u32;let mut weighted=0u32;let mut prior=0u32;
total=total.wrapping_add(vaddvq_u32(sum0));prior=prior.wrapping_add(vaddvq_u32(pre0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));prior=prior.wrapping_add(vaddvq_u32(pre1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st1);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(8))).wrapping_add(prior.wrapping_mul(8)).wrapping_add(weighted);adler_block(state,aa,bb,n%8)
}}
#[unsafe(no_mangle)]
pub extern "C" fn lanes12(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/12; if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(2941245873);let inc=vdupq_n_u32(3167820124);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([1110166813, 3620206713, 3858289701, 2311488481].as_ptr()),s),vld1q_u32([1828481011, 2103839926, 2171870365, 3725587800].as_ptr()));
let mut sum0=vdupq_n_u32(0);let mut pre0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));
let mut sum1=vdupq_n_u32(0);let mut pre1=vdupq_n_u32(0);
let mut st2=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));
let mut sum2=vdupq_n_u32(0);let mut pre2=vdupq_n_u32(0);
for _ in 0..g {
st0=vmlaq_u32(inc,st0,mul);let x0=vshrq_n_u32::<24>(st0);pre0=vaddq_u32(pre0,sum0);sum0=vaddq_u32(sum0,x0);
st1=vmlaq_u32(inc,st1,mul);let x1=vshrq_n_u32::<24>(st1);pre1=vaddq_u32(pre1,sum1);sum1=vaddq_u32(sum1,x1);
st2=vmlaq_u32(inc,st2,mul);let x2=vshrq_n_u32::<24>(st2);pre2=vaddq_u32(pre2,sum2);sum2=vaddq_u32(sum2,x2);
}
let mut total=0u32;let mut weighted=0u32;let mut prior=0u32;
total=total.wrapping_add(vaddvq_u32(sum0));prior=prior.wrapping_add(vaddvq_u32(pre0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([12, 11, 10, 9].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));prior=prior.wrapping_add(vaddvq_u32(pre1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum2));prior=prior.wrapping_add(vaddvq_u32(pre2));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum2,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st2);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(12))).wrapping_add(prior.wrapping_mul(12)).wrapping_add(weighted);adler_block(state,aa,bb,n%12)
}}
#[unsafe(no_mangle)]
pub extern "C" fn lanes16(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/16; if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(2001863745);let inc=vdupq_n_u32(2210837584);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([2958327501, 13966953, 3979436373, 966184785].as_ptr()),s),vld1q_u32([3209768783, 3944666210, 858835033, 3597506020].as_ptr()));
let mut sum0=vdupq_n_u32(0);let mut pre0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([1110166813, 3620206713, 3858289701, 2311488481].as_ptr()),s),vld1q_u32([1828481011, 2103839926, 2171870365, 3725587800].as_ptr()));
let mut sum1=vdupq_n_u32(0);let mut pre1=vdupq_n_u32(0);
let mut st2=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));
let mut sum2=vdupq_n_u32(0);let mut pre2=vdupq_n_u32(0);
let mut st3=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));
let mut sum3=vdupq_n_u32(0);let mut pre3=vdupq_n_u32(0);
for _ in 0..g {
st0=vmlaq_u32(inc,st0,mul);let x0=vshrq_n_u32::<24>(st0);pre0=vaddq_u32(pre0,sum0);sum0=vaddq_u32(sum0,x0);
st1=vmlaq_u32(inc,st1,mul);let x1=vshrq_n_u32::<24>(st1);pre1=vaddq_u32(pre1,sum1);sum1=vaddq_u32(sum1,x1);
st2=vmlaq_u32(inc,st2,mul);let x2=vshrq_n_u32::<24>(st2);pre2=vaddq_u32(pre2,sum2);sum2=vaddq_u32(sum2,x2);
st3=vmlaq_u32(inc,st3,mul);let x3=vshrq_n_u32::<24>(st3);pre3=vaddq_u32(pre3,sum3);sum3=vaddq_u32(sum3,x3);
}
let mut total=0u32;let mut weighted=0u32;let mut prior=0u32;
total=total.wrapping_add(vaddvq_u32(sum0));prior=prior.wrapping_add(vaddvq_u32(pre0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([16, 15, 14, 13].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));prior=prior.wrapping_add(vaddvq_u32(pre1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([12, 11, 10, 9].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum2));prior=prior.wrapping_add(vaddvq_u32(pre2));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum2,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum3));prior=prior.wrapping_add(vaddvq_u32(pre3));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum3,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st3);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(16))).wrapping_add(prior.wrapping_mul(16)).wrapping_add(weighted);adler_block(state,aa,bb,n%16)
}}
#[unsafe(no_mangle)]
pub extern "C" fn lanes24(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/24; if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(307989601);let inc=vdupq_n_u32(1061592568);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([4273232173, 2148889929, 2180188853, 2068359473].as_ptr()),s),vld1q_u32([1840903879, 10667386, 1749784209, 1517051580].as_ptr()));
let mut sum0=vdupq_n_u32(0);let mut pre0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([3152223613, 3917303129, 1440703365, 368839617].as_ptr()),s),vld1q_u32([1107995371, 2282111822, 909079125, 246587312].as_ptr()));
let mut sum1=vdupq_n_u32(0);let mut pre1=vdupq_n_u32(0);
let mut st2=vaddq_u32(vmulq_n_u32(vld1q_u32([2958327501, 13966953, 3979436373, 966184785].as_ptr()),s),vld1q_u32([3209768783, 3944666210, 858835033, 3597506020].as_ptr()));
let mut sum2=vdupq_n_u32(0);let mut pre2=vdupq_n_u32(0);
let mut st3=vaddq_u32(vmulq_n_u32(vld1q_u32([1110166813, 3620206713, 3858289701, 2311488481].as_ptr()),s),vld1q_u32([1828481011, 2103839926, 2171870365, 3725587800].as_ptr()));
let mut sum3=vdupq_n_u32(0);let mut pre3=vdupq_n_u32(0);
let mut st4=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));
let mut sum4=vdupq_n_u32(0);let mut pre4=vdupq_n_u32(0);
let mut st5=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));
let mut sum5=vdupq_n_u32(0);let mut pre5=vdupq_n_u32(0);
for _ in 0..g {
st0=vmlaq_u32(inc,st0,mul);let x0=vshrq_n_u32::<24>(st0);pre0=vaddq_u32(pre0,sum0);sum0=vaddq_u32(sum0,x0);
st1=vmlaq_u32(inc,st1,mul);let x1=vshrq_n_u32::<24>(st1);pre1=vaddq_u32(pre1,sum1);sum1=vaddq_u32(sum1,x1);
st2=vmlaq_u32(inc,st2,mul);let x2=vshrq_n_u32::<24>(st2);pre2=vaddq_u32(pre2,sum2);sum2=vaddq_u32(sum2,x2);
st3=vmlaq_u32(inc,st3,mul);let x3=vshrq_n_u32::<24>(st3);pre3=vaddq_u32(pre3,sum3);sum3=vaddq_u32(sum3,x3);
st4=vmlaq_u32(inc,st4,mul);let x4=vshrq_n_u32::<24>(st4);pre4=vaddq_u32(pre4,sum4);sum4=vaddq_u32(sum4,x4);
st5=vmlaq_u32(inc,st5,mul);let x5=vshrq_n_u32::<24>(st5);pre5=vaddq_u32(pre5,sum5);sum5=vaddq_u32(sum5,x5);
}
let mut total=0u32;let mut weighted=0u32;let mut prior=0u32;
total=total.wrapping_add(vaddvq_u32(sum0));prior=prior.wrapping_add(vaddvq_u32(pre0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([24, 23, 22, 21].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));prior=prior.wrapping_add(vaddvq_u32(pre1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([20, 19, 18, 17].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum2));prior=prior.wrapping_add(vaddvq_u32(pre2));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum2,vld1q_u32([16, 15, 14, 13].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum3));prior=prior.wrapping_add(vaddvq_u32(pre3));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum3,vld1q_u32([12, 11, 10, 9].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum4));prior=prior.wrapping_add(vaddvq_u32(pre4));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum4,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum5));prior=prior.wrapping_add(vaddvq_u32(pre5));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum5,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st5);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(24))).wrapping_add(prior.wrapping_mul(24)).wrapping_add(weighted);adler_block(state,aa,bb,n%24)
}}
#[unsafe(no_mangle)]
pub extern "C" fn lanes32(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/32; if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(666245249);let inc=vdupq_n_u32(95141024);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([871524237, 1431728169, 3121940501, 2656487185].as_ptr()),s),vld1q_u32([3568545599, 3196646290, 1135705545, 2905697428].as_ptr()));
let mut sum0=vdupq_n_u32(0);let mut pre0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([241295837, 3381364281, 4011951845, 2899318689].as_ptr()),s),vld1q_u32([1403547363, 1817577190, 2952982797, 3806682888].as_ptr()));
let mut sum1=vdupq_n_u32(0);let mut pre1=vdupq_n_u32(0);
let mut st2=vaddq_u32(vmulq_n_u32(vld1q_u32([4273232173, 2148889929, 2180188853, 2068359473].as_ptr()),s),vld1q_u32([1840903879, 10667386, 1749784209, 1517051580].as_ptr()));
let mut sum2=vdupq_n_u32(0);let mut pre2=vdupq_n_u32(0);
let mut st3=vaddq_u32(vmulq_n_u32(vld1q_u32([3152223613, 3917303129, 1440703365, 368839617].as_ptr()),s),vld1q_u32([1107995371, 2282111822, 909079125, 246587312].as_ptr()));
let mut sum3=vdupq_n_u32(0);let mut pre3=vdupq_n_u32(0);
let mut st4=vaddq_u32(vmulq_n_u32(vld1q_u32([2958327501, 13966953, 3979436373, 966184785].as_ptr()),s),vld1q_u32([3209768783, 3944666210, 858835033, 3597506020].as_ptr()));
let mut sum4=vdupq_n_u32(0);let mut pre4=vdupq_n_u32(0);
let mut st5=vaddq_u32(vmulq_n_u32(vld1q_u32([1110166813, 3620206713, 3858289701, 2311488481].as_ptr()),s),vld1q_u32([1828481011, 2103839926, 2171870365, 3725587800].as_ptr()));
let mut sum5=vdupq_n_u32(0);let mut pre5=vdupq_n_u32(0);
let mut st6=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));
let mut sum6=vdupq_n_u32(0);let mut pre6=vdupq_n_u32(0);
let mut st7=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));
let mut sum7=vdupq_n_u32(0);let mut pre7=vdupq_n_u32(0);
for _ in 0..g {
st0=vmlaq_u32(inc,st0,mul);let x0=vshrq_n_u32::<24>(st0);pre0=vaddq_u32(pre0,sum0);sum0=vaddq_u32(sum0,x0);
st1=vmlaq_u32(inc,st1,mul);let x1=vshrq_n_u32::<24>(st1);pre1=vaddq_u32(pre1,sum1);sum1=vaddq_u32(sum1,x1);
st2=vmlaq_u32(inc,st2,mul);let x2=vshrq_n_u32::<24>(st2);pre2=vaddq_u32(pre2,sum2);sum2=vaddq_u32(sum2,x2);
st3=vmlaq_u32(inc,st3,mul);let x3=vshrq_n_u32::<24>(st3);pre3=vaddq_u32(pre3,sum3);sum3=vaddq_u32(sum3,x3);
st4=vmlaq_u32(inc,st4,mul);let x4=vshrq_n_u32::<24>(st4);pre4=vaddq_u32(pre4,sum4);sum4=vaddq_u32(sum4,x4);
st5=vmlaq_u32(inc,st5,mul);let x5=vshrq_n_u32::<24>(st5);pre5=vaddq_u32(pre5,sum5);sum5=vaddq_u32(sum5,x5);
st6=vmlaq_u32(inc,st6,mul);let x6=vshrq_n_u32::<24>(st6);pre6=vaddq_u32(pre6,sum6);sum6=vaddq_u32(sum6,x6);
st7=vmlaq_u32(inc,st7,mul);let x7=vshrq_n_u32::<24>(st7);pre7=vaddq_u32(pre7,sum7);sum7=vaddq_u32(sum7,x7);
}
let mut total=0u32;let mut weighted=0u32;let mut prior=0u32;
total=total.wrapping_add(vaddvq_u32(sum0));prior=prior.wrapping_add(vaddvq_u32(pre0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([32, 31, 30, 29].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));prior=prior.wrapping_add(vaddvq_u32(pre1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([28, 27, 26, 25].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum2));prior=prior.wrapping_add(vaddvq_u32(pre2));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum2,vld1q_u32([24, 23, 22, 21].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum3));prior=prior.wrapping_add(vaddvq_u32(pre3));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum3,vld1q_u32([20, 19, 18, 17].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum4));prior=prior.wrapping_add(vaddvq_u32(pre4));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum4,vld1q_u32([16, 15, 14, 13].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum5));prior=prior.wrapping_add(vaddvq_u32(pre5));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum5,vld1q_u32([12, 11, 10, 9].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum6));prior=prior.wrapping_add(vaddvq_u32(pre6));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum6,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum7));prior=prior.wrapping_add(vaddvq_u32(pre7));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum7,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st7);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(32))).wrapping_add(prior.wrapping_mul(32)).wrapping_add(weighted);adler_block(state,aa,bb,n%32)
}}
#[unsafe(no_mangle)]
pub extern "C" fn aggregate16(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/16;if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(2001863745);let inc=vdupq_n_u32(2210837584);let mut prior=vdupq_n_u32(0);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([2958327501, 13966953, 3979436373, 966184785].as_ptr()),s),vld1q_u32([3209768783, 3944666210, 858835033, 3597506020].as_ptr()));let mut sum0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([1110166813, 3620206713, 3858289701, 2311488481].as_ptr()),s),vld1q_u32([1828481011, 2103839926, 2171870365, 3725587800].as_ptr()));let mut sum1=vdupq_n_u32(0);
let mut st2=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));let mut sum2=vdupq_n_u32(0);
let mut st3=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));let mut sum3=vdupq_n_u32(0);
for _ in 0..g {
prior=vaddq_u32(prior,vaddq_u32(vaddq_u32(sum0,sum1),vaddq_u32(sum2,sum3)));
st0=vmlaq_u32(inc,st0,mul);sum0=vaddq_u32(sum0,vshrq_n_u32::<24>(st0));
st1=vmlaq_u32(inc,st1,mul);sum1=vaddq_u32(sum1,vshrq_n_u32::<24>(st1));
st2=vmlaq_u32(inc,st2,mul);sum2=vaddq_u32(sum2,vshrq_n_u32::<24>(st2));
st3=vmlaq_u32(inc,st3,mul);sum3=vaddq_u32(sum3,vshrq_n_u32::<24>(st3));
}
let mut total=0u32;let mut weighted=0u32;let p=vaddvq_u32(prior);
total=total.wrapping_add(vaddvq_u32(sum0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([16, 15, 14, 13].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([12, 11, 10, 9].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum2));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum2,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum3));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum3,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st3);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(16))).wrapping_add(p.wrapping_mul(16)).wrapping_add(weighted);adler_block(state,aa,bb,n%16)
}}
#[unsafe(no_mangle)]
pub extern "C" fn aggregate24(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/24;if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(307989601);let inc=vdupq_n_u32(1061592568);let mut prior=vdupq_n_u32(0);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([4273232173, 2148889929, 2180188853, 2068359473].as_ptr()),s),vld1q_u32([1840903879, 10667386, 1749784209, 1517051580].as_ptr()));let mut sum0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([3152223613, 3917303129, 1440703365, 368839617].as_ptr()),s),vld1q_u32([1107995371, 2282111822, 909079125, 246587312].as_ptr()));let mut sum1=vdupq_n_u32(0);
let mut st2=vaddq_u32(vmulq_n_u32(vld1q_u32([2958327501, 13966953, 3979436373, 966184785].as_ptr()),s),vld1q_u32([3209768783, 3944666210, 858835033, 3597506020].as_ptr()));let mut sum2=vdupq_n_u32(0);
let mut st3=vaddq_u32(vmulq_n_u32(vld1q_u32([1110166813, 3620206713, 3858289701, 2311488481].as_ptr()),s),vld1q_u32([1828481011, 2103839926, 2171870365, 3725587800].as_ptr()));let mut sum3=vdupq_n_u32(0);
let mut st4=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));let mut sum4=vdupq_n_u32(0);
let mut st5=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));let mut sum5=vdupq_n_u32(0);
for _ in 0..g {
prior=vaddq_u32(prior,vaddq_u32(vaddq_u32(sum0,vaddq_u32(sum1,sum2)),vaddq_u32(sum3,vaddq_u32(sum4,sum5))));
st0=vmlaq_u32(inc,st0,mul);sum0=vaddq_u32(sum0,vshrq_n_u32::<24>(st0));
st1=vmlaq_u32(inc,st1,mul);sum1=vaddq_u32(sum1,vshrq_n_u32::<24>(st1));
st2=vmlaq_u32(inc,st2,mul);sum2=vaddq_u32(sum2,vshrq_n_u32::<24>(st2));
st3=vmlaq_u32(inc,st3,mul);sum3=vaddq_u32(sum3,vshrq_n_u32::<24>(st3));
st4=vmlaq_u32(inc,st4,mul);sum4=vaddq_u32(sum4,vshrq_n_u32::<24>(st4));
st5=vmlaq_u32(inc,st5,mul);sum5=vaddq_u32(sum5,vshrq_n_u32::<24>(st5));
}
let mut total=0u32;let mut weighted=0u32;let p=vaddvq_u32(prior);
total=total.wrapping_add(vaddvq_u32(sum0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([24, 23, 22, 21].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([20, 19, 18, 17].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum2));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum2,vld1q_u32([16, 15, 14, 13].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum3));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum3,vld1q_u32([12, 11, 10, 9].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum4));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum4,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum5));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum5,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st5);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(24))).wrapping_add(p.wrapping_mul(24)).wrapping_add(weighted);adler_block(state,aa,bb,n%24)
}}
#[unsafe(no_mangle)]
pub extern "C" fn aggregate32(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/32;if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(666245249);let inc=vdupq_n_u32(95141024);let mut prior=vdupq_n_u32(0);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([871524237, 1431728169, 3121940501, 2656487185].as_ptr()),s),vld1q_u32([3568545599, 3196646290, 1135705545, 2905697428].as_ptr()));let mut sum0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([241295837, 3381364281, 4011951845, 2899318689].as_ptr()),s),vld1q_u32([1403547363, 1817577190, 2952982797, 3806682888].as_ptr()));let mut sum1=vdupq_n_u32(0);
let mut st2=vaddq_u32(vmulq_n_u32(vld1q_u32([4273232173, 2148889929, 2180188853, 2068359473].as_ptr()),s),vld1q_u32([1840903879, 10667386, 1749784209, 1517051580].as_ptr()));let mut sum2=vdupq_n_u32(0);
let mut st3=vaddq_u32(vmulq_n_u32(vld1q_u32([3152223613, 3917303129, 1440703365, 368839617].as_ptr()),s),vld1q_u32([1107995371, 2282111822, 909079125, 246587312].as_ptr()));let mut sum3=vdupq_n_u32(0);
let mut st4=vaddq_u32(vmulq_n_u32(vld1q_u32([2958327501, 13966953, 3979436373, 966184785].as_ptr()),s),vld1q_u32([3209768783, 3944666210, 858835033, 3597506020].as_ptr()));let mut sum4=vdupq_n_u32(0);
let mut st5=vaddq_u32(vmulq_n_u32(vld1q_u32([1110166813, 3620206713, 3858289701, 2311488481].as_ptr()),s),vld1q_u32([1828481011, 2103839926, 2171870365, 3725587800].as_ptr()));let mut sum5=vdupq_n_u32(0);
let mut st6=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));let mut sum6=vdupq_n_u32(0);
let mut st7=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));let mut sum7=vdupq_n_u32(0);
for _ in 0..g {
prior=vaddq_u32(prior,vaddq_u32(vaddq_u32(vaddq_u32(sum0,sum1),vaddq_u32(sum2,sum3)),vaddq_u32(vaddq_u32(sum4,sum5),vaddq_u32(sum6,sum7))));
st0=vmlaq_u32(inc,st0,mul);sum0=vaddq_u32(sum0,vshrq_n_u32::<24>(st0));
st1=vmlaq_u32(inc,st1,mul);sum1=vaddq_u32(sum1,vshrq_n_u32::<24>(st1));
st2=vmlaq_u32(inc,st2,mul);sum2=vaddq_u32(sum2,vshrq_n_u32::<24>(st2));
st3=vmlaq_u32(inc,st3,mul);sum3=vaddq_u32(sum3,vshrq_n_u32::<24>(st3));
st4=vmlaq_u32(inc,st4,mul);sum4=vaddq_u32(sum4,vshrq_n_u32::<24>(st4));
st5=vmlaq_u32(inc,st5,mul);sum5=vaddq_u32(sum5,vshrq_n_u32::<24>(st5));
st6=vmlaq_u32(inc,st6,mul);sum6=vaddq_u32(sum6,vshrq_n_u32::<24>(st6));
st7=vmlaq_u32(inc,st7,mul);sum7=vaddq_u32(sum7,vshrq_n_u32::<24>(st7));
}
let mut total=0u32;let mut weighted=0u32;let p=vaddvq_u32(prior);
total=total.wrapping_add(vaddvq_u32(sum0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([32, 31, 30, 29].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([28, 27, 26, 25].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum2));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum2,vld1q_u32([24, 23, 22, 21].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum3));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum3,vld1q_u32([20, 19, 18, 17].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum4));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum4,vld1q_u32([16, 15, 14, 13].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum5));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum5,vld1q_u32([12, 11, 10, 9].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum6));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum6,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum7));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum7,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st7);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(32))).wrapping_add(p.wrapping_mul(32)).wrapping_add(weighted);adler_block(state,aa,bb,n%32)
}}
#[unsafe(no_mangle)]
pub extern "C" fn aggregate40(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/40;if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(629287073);let inc=vdupq_n_u32(2426187848);let mut prior=vdupq_n_u32(0);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([1058548205, 3977481993, 3437025653, 2722670833].as_ptr()),s),vld1q_u32([73676983, 3992829610, 182672897, 2408062828].as_ptr()));let mut sum0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([2961807933, 3664126745, 916241989, 3464636289].as_ptr()),s),vld1q_u32([3563688923, 2266478462, 1997371589, 1903792992].as_ptr()));let mut sum1=vdupq_n_u32(0);
let mut st2=vaddq_u32(vmulq_n_u32(vld1q_u32([871524237, 1431728169, 3121940501, 2656487185].as_ptr()),s),vld1q_u32([3568545599, 3196646290, 1135705545, 2905697428].as_ptr()));let mut sum2=vdupq_n_u32(0);
let mut st3=vaddq_u32(vmulq_n_u32(vld1q_u32([241295837, 3381364281, 4011951845, 2899318689].as_ptr()),s),vld1q_u32([1403547363, 1817577190, 2952982797, 3806682888].as_ptr()));let mut sum3=vdupq_n_u32(0);
let mut st4=vaddq_u32(vmulq_n_u32(vld1q_u32([4273232173, 2148889929, 2180188853, 2068359473].as_ptr()),s),vld1q_u32([1840903879, 10667386, 1749784209, 1517051580].as_ptr()));let mut sum4=vdupq_n_u32(0);
let mut st5=vaddq_u32(vmulq_n_u32(vld1q_u32([3152223613, 3917303129, 1440703365, 368839617].as_ptr()),s),vld1q_u32([1107995371, 2282111822, 909079125, 246587312].as_ptr()));let mut sum5=vdupq_n_u32(0);
let mut st6=vaddq_u32(vmulq_n_u32(vld1q_u32([2958327501, 13966953, 3979436373, 966184785].as_ptr()),s),vld1q_u32([3209768783, 3944666210, 858835033, 3597506020].as_ptr()));let mut sum6=vdupq_n_u32(0);
let mut st7=vaddq_u32(vmulq_n_u32(vld1q_u32([1110166813, 3620206713, 3858289701, 2311488481].as_ptr()),s),vld1q_u32([1828481011, 2103839926, 2171870365, 3725587800].as_ptr()));let mut sum7=vdupq_n_u32(0);
let mut st8=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));let mut sum8=vdupq_n_u32(0);
let mut st9=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));let mut sum9=vdupq_n_u32(0);
for _ in 0..g {
prior=vaddq_u32(prior,vaddq_u32(vaddq_u32(vaddq_u32(sum0,sum1),vaddq_u32(sum2,vaddq_u32(sum3,sum4))),vaddq_u32(vaddq_u32(sum5,sum6),vaddq_u32(sum7,vaddq_u32(sum8,sum9)))));
st0=vmlaq_u32(inc,st0,mul);sum0=vaddq_u32(sum0,vshrq_n_u32::<24>(st0));
st1=vmlaq_u32(inc,st1,mul);sum1=vaddq_u32(sum1,vshrq_n_u32::<24>(st1));
st2=vmlaq_u32(inc,st2,mul);sum2=vaddq_u32(sum2,vshrq_n_u32::<24>(st2));
st3=vmlaq_u32(inc,st3,mul);sum3=vaddq_u32(sum3,vshrq_n_u32::<24>(st3));
st4=vmlaq_u32(inc,st4,mul);sum4=vaddq_u32(sum4,vshrq_n_u32::<24>(st4));
st5=vmlaq_u32(inc,st5,mul);sum5=vaddq_u32(sum5,vshrq_n_u32::<24>(st5));
st6=vmlaq_u32(inc,st6,mul);sum6=vaddq_u32(sum6,vshrq_n_u32::<24>(st6));
st7=vmlaq_u32(inc,st7,mul);sum7=vaddq_u32(sum7,vshrq_n_u32::<24>(st7));
st8=vmlaq_u32(inc,st8,mul);sum8=vaddq_u32(sum8,vshrq_n_u32::<24>(st8));
st9=vmlaq_u32(inc,st9,mul);sum9=vaddq_u32(sum9,vshrq_n_u32::<24>(st9));
}
let mut total=0u32;let mut weighted=0u32;let p=vaddvq_u32(prior);
total=total.wrapping_add(vaddvq_u32(sum0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([40, 39, 38, 37].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([36, 35, 34, 33].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum2));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum2,vld1q_u32([32, 31, 30, 29].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum3));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum3,vld1q_u32([28, 27, 26, 25].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum4));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum4,vld1q_u32([24, 23, 22, 21].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum5));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum5,vld1q_u32([20, 19, 18, 17].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum6));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum6,vld1q_u32([16, 15, 14, 13].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum7));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum7,vld1q_u32([12, 11, 10, 9].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum8));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum8,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum9));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum9,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st9);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(40))).wrapping_add(p.wrapping_mul(40)).wrapping_add(weighted);adler_block(state,aa,bb,n%40)
}}
#[unsafe(no_mangle)]
pub extern "C" fn aggregate48(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/48;if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(3186638017);let inc=vdupq_n_u32(1855199472);let mut prior=vdupq_n_u32(0);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([335487053, 3529003497, 3739221717, 1941294801].as_ptr()),s),vld1q_u32([3484775215, 1411483330, 113645369, 3327121220].as_ptr()));let mut sum0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([2198587037, 3188761593, 1266583973, 2975972193].as_ptr()),s),vld1q_u32([602274259, 373404950, 991029629, 747936952].as_ptr()));let mut sum1=vdupq_n_u32(0);
let mut st2=vaddq_u32(vmulq_n_u32(vld1q_u32([1058548205, 3977481993, 3437025653, 2722670833].as_ptr()),s),vld1q_u32([73676983, 3992829610, 182672897, 2408062828].as_ptr()));let mut sum2=vdupq_n_u32(0);
let mut st3=vaddq_u32(vmulq_n_u32(vld1q_u32([2961807933, 3664126745, 916241989, 3464636289].as_ptr()),s),vld1q_u32([3563688923, 2266478462, 1997371589, 1903792992].as_ptr()));let mut sum3=vdupq_n_u32(0);
let mut st4=vaddq_u32(vmulq_n_u32(vld1q_u32([871524237, 1431728169, 3121940501, 2656487185].as_ptr()),s),vld1q_u32([3568545599, 3196646290, 1135705545, 2905697428].as_ptr()));let mut sum4=vdupq_n_u32(0);
let mut st5=vaddq_u32(vmulq_n_u32(vld1q_u32([241295837, 3381364281, 4011951845, 2899318689].as_ptr()),s),vld1q_u32([1403547363, 1817577190, 2952982797, 3806682888].as_ptr()));let mut sum5=vdupq_n_u32(0);
let mut st6=vaddq_u32(vmulq_n_u32(vld1q_u32([4273232173, 2148889929, 2180188853, 2068359473].as_ptr()),s),vld1q_u32([1840903879, 10667386, 1749784209, 1517051580].as_ptr()));let mut sum6=vdupq_n_u32(0);
let mut st7=vaddq_u32(vmulq_n_u32(vld1q_u32([3152223613, 3917303129, 1440703365, 368839617].as_ptr()),s),vld1q_u32([1107995371, 2282111822, 909079125, 246587312].as_ptr()));let mut sum7=vdupq_n_u32(0);
let mut st8=vaddq_u32(vmulq_n_u32(vld1q_u32([2958327501, 13966953, 3979436373, 966184785].as_ptr()),s),vld1q_u32([3209768783, 3944666210, 858835033, 3597506020].as_ptr()));let mut sum8=vdupq_n_u32(0);
let mut st9=vaddq_u32(vmulq_n_u32(vld1q_u32([1110166813, 3620206713, 3858289701, 2311488481].as_ptr()),s),vld1q_u32([1828481011, 2103839926, 2171870365, 3725587800].as_ptr()));let mut sum9=vdupq_n_u32(0);
let mut st10=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));let mut sum10=vdupq_n_u32(0);
let mut st11=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));let mut sum11=vdupq_n_u32(0);
for _ in 0..g {
prior=vaddq_u32(prior,vaddq_u32(vaddq_u32(vaddq_u32(sum0,vaddq_u32(sum1,sum2)),vaddq_u32(sum3,vaddq_u32(sum4,sum5))),vaddq_u32(vaddq_u32(sum6,vaddq_u32(sum7,sum8)),vaddq_u32(sum9,vaddq_u32(sum10,sum11)))));
st0=vmlaq_u32(inc,st0,mul);sum0=vaddq_u32(sum0,vshrq_n_u32::<24>(st0));
st1=vmlaq_u32(inc,st1,mul);sum1=vaddq_u32(sum1,vshrq_n_u32::<24>(st1));
st2=vmlaq_u32(inc,st2,mul);sum2=vaddq_u32(sum2,vshrq_n_u32::<24>(st2));
st3=vmlaq_u32(inc,st3,mul);sum3=vaddq_u32(sum3,vshrq_n_u32::<24>(st3));
st4=vmlaq_u32(inc,st4,mul);sum4=vaddq_u32(sum4,vshrq_n_u32::<24>(st4));
st5=vmlaq_u32(inc,st5,mul);sum5=vaddq_u32(sum5,vshrq_n_u32::<24>(st5));
st6=vmlaq_u32(inc,st6,mul);sum6=vaddq_u32(sum6,vshrq_n_u32::<24>(st6));
st7=vmlaq_u32(inc,st7,mul);sum7=vaddq_u32(sum7,vshrq_n_u32::<24>(st7));
st8=vmlaq_u32(inc,st8,mul);sum8=vaddq_u32(sum8,vshrq_n_u32::<24>(st8));
st9=vmlaq_u32(inc,st9,mul);sum9=vaddq_u32(sum9,vshrq_n_u32::<24>(st9));
st10=vmlaq_u32(inc,st10,mul);sum10=vaddq_u32(sum10,vshrq_n_u32::<24>(st10));
st11=vmlaq_u32(inc,st11,mul);sum11=vaddq_u32(sum11,vshrq_n_u32::<24>(st11));
}
let mut total=0u32;let mut weighted=0u32;let p=vaddvq_u32(prior);
total=total.wrapping_add(vaddvq_u32(sum0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([48, 47, 46, 45].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([44, 43, 42, 41].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum2));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum2,vld1q_u32([40, 39, 38, 37].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum3));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum3,vld1q_u32([36, 35, 34, 33].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum4));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum4,vld1q_u32([32, 31, 30, 29].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum5));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum5,vld1q_u32([28, 27, 26, 25].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum6));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum6,vld1q_u32([24, 23, 22, 21].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum7));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum7,vld1q_u32([20, 19, 18, 17].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum8));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum8,vld1q_u32([16, 15, 14, 13].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum9));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum9,vld1q_u32([12, 11, 10, 9].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum10));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum10,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum11));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum11,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st11);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(48))).wrapping_add(p.wrapping_mul(48)).wrapping_add(weighted);adler_block(state,aa,bb,n%48)
}}
#[unsafe(no_mangle)]
pub extern "C" fn aggregate56(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/56;if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(1765856481);let inc=vdupq_n_u32(2640352920);let mut prior=vdupq_n_u32(0);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([1364249261, 482359497, 2550396981, 2319825073].as_ptr()),s),vld1q_u32([2211790503, 59288538, 2804058481, 3892048924].as_ptr()));let mut sum0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([3597264637, 2753464537, 3712248069, 3217969985].as_ptr()),s),vld1q_u32([1043955915, 3799932846, 1861690165, 3341802256].as_ptr()));let mut sum1=vdupq_n_u32(0);
let mut st2=vaddq_u32(vmulq_n_u32(vld1q_u32([335487053, 3529003497, 3739221717, 1941294801].as_ptr()),s),vld1q_u32([3484775215, 1411483330, 113645369, 3327121220].as_ptr()));let mut sum2=vdupq_n_u32(0);
let mut st3=vaddq_u32(vmulq_n_u32(vld1q_u32([2198587037, 3188761593, 1266583973, 2975972193].as_ptr()),s),vld1q_u32([602274259, 373404950, 991029629, 747936952].as_ptr()));let mut sum3=vdupq_n_u32(0);
let mut st4=vaddq_u32(vmulq_n_u32(vld1q_u32([1058548205, 3977481993, 3437025653, 2722670833].as_ptr()),s),vld1q_u32([73676983, 3992829610, 182672897, 2408062828].as_ptr()));let mut sum4=vdupq_n_u32(0);
let mut st5=vaddq_u32(vmulq_n_u32(vld1q_u32([2961807933, 3664126745, 916241989, 3464636289].as_ptr()),s),vld1q_u32([3563688923, 2266478462, 1997371589, 1903792992].as_ptr()));let mut sum5=vdupq_n_u32(0);
let mut st6=vaddq_u32(vmulq_n_u32(vld1q_u32([871524237, 1431728169, 3121940501, 2656487185].as_ptr()),s),vld1q_u32([3568545599, 3196646290, 1135705545, 2905697428].as_ptr()));let mut sum6=vdupq_n_u32(0);
let mut st7=vaddq_u32(vmulq_n_u32(vld1q_u32([241295837, 3381364281, 4011951845, 2899318689].as_ptr()),s),vld1q_u32([1403547363, 1817577190, 2952982797, 3806682888].as_ptr()));let mut sum7=vdupq_n_u32(0);
let mut st8=vaddq_u32(vmulq_n_u32(vld1q_u32([4273232173, 2148889929, 2180188853, 2068359473].as_ptr()),s),vld1q_u32([1840903879, 10667386, 1749784209, 1517051580].as_ptr()));let mut sum8=vdupq_n_u32(0);
let mut st9=vaddq_u32(vmulq_n_u32(vld1q_u32([3152223613, 3917303129, 1440703365, 368839617].as_ptr()),s),vld1q_u32([1107995371, 2282111822, 909079125, 246587312].as_ptr()));let mut sum9=vdupq_n_u32(0);
let mut st10=vaddq_u32(vmulq_n_u32(vld1q_u32([2958327501, 13966953, 3979436373, 966184785].as_ptr()),s),vld1q_u32([3209768783, 3944666210, 858835033, 3597506020].as_ptr()));let mut sum10=vdupq_n_u32(0);
let mut st11=vaddq_u32(vmulq_n_u32(vld1q_u32([1110166813, 3620206713, 3858289701, 2311488481].as_ptr()),s),vld1q_u32([1828481011, 2103839926, 2171870365, 3725587800].as_ptr()));let mut sum11=vdupq_n_u32(0);
let mut st12=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));let mut sum12=vdupq_n_u32(0);
let mut st13=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));let mut sum13=vdupq_n_u32(0);
for _ in 0..g {
prior=vaddq_u32(prior,vaddq_u32(vaddq_u32(vaddq_u32(sum0,vaddq_u32(sum1,sum2)),vaddq_u32(vaddq_u32(sum3,sum4),vaddq_u32(sum5,sum6))),vaddq_u32(vaddq_u32(sum7,vaddq_u32(sum8,sum9)),vaddq_u32(vaddq_u32(sum10,sum11),vaddq_u32(sum12,sum13)))));
st0=vmlaq_u32(inc,st0,mul);sum0=vaddq_u32(sum0,vshrq_n_u32::<24>(st0));
st1=vmlaq_u32(inc,st1,mul);sum1=vaddq_u32(sum1,vshrq_n_u32::<24>(st1));
st2=vmlaq_u32(inc,st2,mul);sum2=vaddq_u32(sum2,vshrq_n_u32::<24>(st2));
st3=vmlaq_u32(inc,st3,mul);sum3=vaddq_u32(sum3,vshrq_n_u32::<24>(st3));
st4=vmlaq_u32(inc,st4,mul);sum4=vaddq_u32(sum4,vshrq_n_u32::<24>(st4));
st5=vmlaq_u32(inc,st5,mul);sum5=vaddq_u32(sum5,vshrq_n_u32::<24>(st5));
st6=vmlaq_u32(inc,st6,mul);sum6=vaddq_u32(sum6,vshrq_n_u32::<24>(st6));
st7=vmlaq_u32(inc,st7,mul);sum7=vaddq_u32(sum7,vshrq_n_u32::<24>(st7));
st8=vmlaq_u32(inc,st8,mul);sum8=vaddq_u32(sum8,vshrq_n_u32::<24>(st8));
st9=vmlaq_u32(inc,st9,mul);sum9=vaddq_u32(sum9,vshrq_n_u32::<24>(st9));
st10=vmlaq_u32(inc,st10,mul);sum10=vaddq_u32(sum10,vshrq_n_u32::<24>(st10));
st11=vmlaq_u32(inc,st11,mul);sum11=vaddq_u32(sum11,vshrq_n_u32::<24>(st11));
st12=vmlaq_u32(inc,st12,mul);sum12=vaddq_u32(sum12,vshrq_n_u32::<24>(st12));
st13=vmlaq_u32(inc,st13,mul);sum13=vaddq_u32(sum13,vshrq_n_u32::<24>(st13));
}
let mut total=0u32;let mut weighted=0u32;let p=vaddvq_u32(prior);
total=total.wrapping_add(vaddvq_u32(sum0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([56, 55, 54, 53].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([52, 51, 50, 49].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum2));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum2,vld1q_u32([48, 47, 46, 45].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum3));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum3,vld1q_u32([44, 43, 42, 41].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum4));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum4,vld1q_u32([40, 39, 38, 37].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum5));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum5,vld1q_u32([36, 35, 34, 33].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum6));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum6,vld1q_u32([32, 31, 30, 29].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum7));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum7,vld1q_u32([28, 27, 26, 25].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum8));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum8,vld1q_u32([24, 23, 22, 21].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum9));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum9,vld1q_u32([20, 19, 18, 17].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum10));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum10,vld1q_u32([16, 15, 14, 13].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum11));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum11,vld1q_u32([12, 11, 10, 9].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum12));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum12,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum13));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum13,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st13);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(56))).wrapping_add(p.wrapping_mul(56)).wrapping_add(weighted);adler_block(state,aa,bb,n%56)
}}
#[unsafe(no_mangle)]
pub extern "C" fn aggregate64(s:u32,a:u32,b:u32,n:u32)->u32{unsafe{
let g=n/64;if g==0{return adler_block(s,a,b,n);}
let mul=vdupq_n_u32(667185409);let inc=vdupq_n_u32(1956956480);let mut prior=vdupq_n_u32(0);
let mut st0=vaddq_u32(vmulq_n_u32(vld1q_u32([646359309, 511099817, 4185802133, 3333416593].as_ptr()),s),vld1q_u32([2947906335, 2109443570, 908432553, 2048120308].as_ptr()));let mut sum0=vdupq_n_u32(0);
let mut st1=vaddq_u32(vmulq_n_u32(vld1q_u32([2968877917, 3618853305, 1639701605, 1446473505].as_ptr()),s),vld1q_u32([998508739, 3098285894, 1950877165, 1788391016].as_ptr()));let mut sum1=vdupq_n_u32(0);
let mut st2=vaddq_u32(vmulq_n_u32(vld1q_u32([1364249261, 482359497, 2550396981, 2319825073].as_ptr()),s),vld1q_u32([2211790503, 59288538, 2804058481, 3892048924].as_ptr()));let mut sum2=vdupq_n_u32(0);
let mut st3=vaddq_u32(vmulq_n_u32(vld1q_u32([3597264637, 2753464537, 3712248069, 3217969985].as_ptr()),s),vld1q_u32([1043955915, 3799932846, 1861690165, 3341802256].as_ptr()));let mut sum3=vdupq_n_u32(0);
let mut st4=vaddq_u32(vmulq_n_u32(vld1q_u32([335487053, 3529003497, 3739221717, 1941294801].as_ptr()),s),vld1q_u32([3484775215, 1411483330, 113645369, 3327121220].as_ptr()));let mut sum4=vdupq_n_u32(0);
let mut st5=vaddq_u32(vmulq_n_u32(vld1q_u32([2198587037, 3188761593, 1266583973, 2975972193].as_ptr()),s),vld1q_u32([602274259, 373404950, 991029629, 747936952].as_ptr()));let mut sum5=vdupq_n_u32(0);
let mut st6=vaddq_u32(vmulq_n_u32(vld1q_u32([1058548205, 3977481993, 3437025653, 2722670833].as_ptr()),s),vld1q_u32([73676983, 3992829610, 182672897, 2408062828].as_ptr()));let mut sum6=vdupq_n_u32(0);
let mut st7=vaddq_u32(vmulq_n_u32(vld1q_u32([2961807933, 3664126745, 916241989, 3464636289].as_ptr()),s),vld1q_u32([3563688923, 2266478462, 1997371589, 1903792992].as_ptr()));let mut sum7=vdupq_n_u32(0);
let mut st8=vaddq_u32(vmulq_n_u32(vld1q_u32([871524237, 1431728169, 3121940501, 2656487185].as_ptr()),s),vld1q_u32([3568545599, 3196646290, 1135705545, 2905697428].as_ptr()));let mut sum8=vdupq_n_u32(0);
let mut st9=vaddq_u32(vmulq_n_u32(vld1q_u32([241295837, 3381364281, 4011951845, 2899318689].as_ptr()),s),vld1q_u32([1403547363, 1817577190, 2952982797, 3806682888].as_ptr()));let mut sum9=vdupq_n_u32(0);
let mut st10=vaddq_u32(vmulq_n_u32(vld1q_u32([4273232173, 2148889929, 2180188853, 2068359473].as_ptr()),s),vld1q_u32([1840903879, 10667386, 1749784209, 1517051580].as_ptr()));let mut sum10=vdupq_n_u32(0);
let mut st11=vaddq_u32(vmulq_n_u32(vld1q_u32([3152223613, 3917303129, 1440703365, 368839617].as_ptr()),s),vld1q_u32([1107995371, 2282111822, 909079125, 246587312].as_ptr()));let mut sum11=vdupq_n_u32(0);
let mut st12=vaddq_u32(vmulq_n_u32(vld1q_u32([2958327501, 13966953, 3979436373, 966184785].as_ptr()),s),vld1q_u32([3209768783, 3944666210, 858835033, 3597506020].as_ptr()));let mut sum12=vdupq_n_u32(0);
let mut st13=vaddq_u32(vmulq_n_u32(vld1q_u32([1110166813, 3620206713, 3858289701, 2311488481].as_ptr()),s),vld1q_u32([1828481011, 2103839926, 2171870365, 3725587800].as_ptr()));let mut sum13=vdupq_n_u32(0);
let mut st14=vaddq_u32(vmulq_n_u32(vld1q_u32([4170799213, 1537862537, 1541049333, 1758050673].as_ptr()),s),vld1q_u32([3566696663, 793034826, 3468964641, 3875385868].as_ptr()));let mut sum14=vdupq_n_u32(0);
let mut st15=vaddq_u32(vmulq_n_u32(vld1q_u32([3458887869, 1669859225, 4276115653, 1].as_ptr()),s),vld1q_u32([1869465083, 4150723358, 634785765, 0].as_ptr()));let mut sum15=vdupq_n_u32(0);
for _ in 0..g {
prior=vaddq_u32(prior,vaddq_u32(vaddq_u32(vaddq_u32(vaddq_u32(sum0,sum1),vaddq_u32(sum2,sum3)),vaddq_u32(vaddq_u32(sum4,sum5),vaddq_u32(sum6,sum7))),vaddq_u32(vaddq_u32(vaddq_u32(sum8,sum9),vaddq_u32(sum10,sum11)),vaddq_u32(vaddq_u32(sum12,sum13),vaddq_u32(sum14,sum15)))));
st0=vmlaq_u32(inc,st0,mul);sum0=vaddq_u32(sum0,vshrq_n_u32::<24>(st0));
st1=vmlaq_u32(inc,st1,mul);sum1=vaddq_u32(sum1,vshrq_n_u32::<24>(st1));
st2=vmlaq_u32(inc,st2,mul);sum2=vaddq_u32(sum2,vshrq_n_u32::<24>(st2));
st3=vmlaq_u32(inc,st3,mul);sum3=vaddq_u32(sum3,vshrq_n_u32::<24>(st3));
st4=vmlaq_u32(inc,st4,mul);sum4=vaddq_u32(sum4,vshrq_n_u32::<24>(st4));
st5=vmlaq_u32(inc,st5,mul);sum5=vaddq_u32(sum5,vshrq_n_u32::<24>(st5));
st6=vmlaq_u32(inc,st6,mul);sum6=vaddq_u32(sum6,vshrq_n_u32::<24>(st6));
st7=vmlaq_u32(inc,st7,mul);sum7=vaddq_u32(sum7,vshrq_n_u32::<24>(st7));
st8=vmlaq_u32(inc,st8,mul);sum8=vaddq_u32(sum8,vshrq_n_u32::<24>(st8));
st9=vmlaq_u32(inc,st9,mul);sum9=vaddq_u32(sum9,vshrq_n_u32::<24>(st9));
st10=vmlaq_u32(inc,st10,mul);sum10=vaddq_u32(sum10,vshrq_n_u32::<24>(st10));
st11=vmlaq_u32(inc,st11,mul);sum11=vaddq_u32(sum11,vshrq_n_u32::<24>(st11));
st12=vmlaq_u32(inc,st12,mul);sum12=vaddq_u32(sum12,vshrq_n_u32::<24>(st12));
st13=vmlaq_u32(inc,st13,mul);sum13=vaddq_u32(sum13,vshrq_n_u32::<24>(st13));
st14=vmlaq_u32(inc,st14,mul);sum14=vaddq_u32(sum14,vshrq_n_u32::<24>(st14));
st15=vmlaq_u32(inc,st15,mul);sum15=vaddq_u32(sum15,vshrq_n_u32::<24>(st15));
}
let mut total=0u32;let mut weighted=0u32;let p=vaddvq_u32(prior);
total=total.wrapping_add(vaddvq_u32(sum0));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum0,vld1q_u32([64, 63, 62, 61].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum1));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum1,vld1q_u32([60, 59, 58, 57].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum2));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum2,vld1q_u32([56, 55, 54, 53].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum3));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum3,vld1q_u32([52, 51, 50, 49].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum4));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum4,vld1q_u32([48, 47, 46, 45].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum5));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum5,vld1q_u32([44, 43, 42, 41].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum6));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum6,vld1q_u32([40, 39, 38, 37].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum7));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum7,vld1q_u32([36, 35, 34, 33].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum8));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum8,vld1q_u32([32, 31, 30, 29].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum9));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum9,vld1q_u32([28, 27, 26, 25].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum10));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum10,vld1q_u32([24, 23, 22, 21].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum11));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum11,vld1q_u32([20, 19, 18, 17].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum12));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum12,vld1q_u32([16, 15, 14, 13].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum13));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum13,vld1q_u32([12, 11, 10, 9].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum14));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum14,vld1q_u32([8, 7, 6, 5].as_ptr()))));
total=total.wrapping_add(vaddvq_u32(sum15));weighted=weighted.wrapping_add(vaddvq_u32(vmulq_u32(sum15,vld1q_u32([4, 3, 2, 1].as_ptr()))));
let state=vgetq_lane_u32::<3>(st15);let aa=a.wrapping_add(total);let bb=b.wrapping_add(a.wrapping_mul(g.wrapping_mul(64))).wrapping_add(p.wrapping_mul(64)).wrapping_add(weighted);adler_block(state,aa,bb,n%64)
}}
