// SPDX-License-Identifier: LicenseRef-MITNC-1.0
use core::arch::{aarch64::*,asm};
#[inline(always)]
unsafe fn udot(mut a:uint32x4_t,b:uint8x16_t,c:uint8x16_t)->uint32x4_t{
 unsafe {asm!("udot {a:v}.4s,{b:v}.16b,{c:v}.16b",a=inout(vreg) a,b=in(vreg)b,c=in(vreg)c,options(pure,nomem,nostack,preserves_flags));}
 a
}
#[inline(always)]
fn rev(s:u32)->u32{s.wrapping_mul(0xfee058c5).wrapping_add(0x25d60fe5)}

#[unsafe(no_mangle)]
pub extern "C" fn dot32_tbl_t(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/32;n%=32; if groups!=0{
 let mut x=s;
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let mut prior=vdupq_n_u32(0); let mut total0=vdupq_n_u32(0); let mut total1=vdupq_n_u32(0); let mut weighted=vdupq_n_u32(0); let ones=vdupq_n_u8(1);
 let idx=vld1q_u8([3,7,11,15,19,23,27,31,35,39,43,47,51,55,59,63].as_ptr());
 let weights0=vld1q_u8([32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17].as_ptr());
 let weights1=vld1q_u8([16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1].as_ptr());
 for _ in 0..groups { prior=vaddq_u32(prior,total0); prior=vaddq_u32(prior,total1);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vqtbl4q_u8(uint8x16x4_t(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1),vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)),idx);
 total0=udot(total0,packed,ones); weighted=udot(weighted,packed,weights0);
 let packed=vqtbl4q_u8(uint8x16x4_t(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5),vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)),idx);
 total1=udot(total1,packed,ones); weighted=udot(weighted,packed,weights1);
 }
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(prior).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(weighted));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(total0,total1)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn dot32_tbl_w(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/32;n%=32; if groups!=0{
 let mut x=s;
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let mut prior=vdupq_n_u32(0); let mut total=vdupq_n_u32(0); let mut weighted0=vdupq_n_u32(0); let mut weighted1=vdupq_n_u32(0); let ones=vdupq_n_u8(1);
 let idx=vld1q_u8([3,7,11,15,19,23,27,31,35,39,43,47,51,55,59,63].as_ptr());
 let weights0=vld1q_u8([32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17].as_ptr());
 let weights1=vld1q_u8([16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1].as_ptr());
 for _ in 0..groups { prior=vaddq_u32(prior,total);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vqtbl4q_u8(uint8x16x4_t(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1),vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)),idx);
 total=udot(total,packed,ones); weighted0=udot(weighted0,packed,weights0);
 let packed=vqtbl4q_u8(uint8x16x4_t(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5),vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)),idx);
 total=udot(total,packed,ones); weighted1=udot(weighted1,packed,weights1);
 }
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(prior).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(vaddq_u32(weighted0,weighted1)));
 a=a.wrapping_add(vaddvq_u32(total));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn dot32_tbl_tw(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/32;n%=32; if groups!=0{
 let mut x=s;
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let mut prior=vdupq_n_u32(0); let mut total0=vdupq_n_u32(0); let mut total1=vdupq_n_u32(0); let mut weighted0=vdupq_n_u32(0); let mut weighted1=vdupq_n_u32(0); let ones=vdupq_n_u8(1);
 let idx=vld1q_u8([3,7,11,15,19,23,27,31,35,39,43,47,51,55,59,63].as_ptr());
 let weights0=vld1q_u8([32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17].as_ptr());
 let weights1=vld1q_u8([16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1].as_ptr());
 for _ in 0..groups { prior=vaddq_u32(prior,total0); prior=vaddq_u32(prior,total1);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vqtbl4q_u8(uint8x16x4_t(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1),vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)),idx);
 total0=udot(total0,packed,ones); weighted0=udot(weighted0,packed,weights0);
 let packed=vqtbl4q_u8(uint8x16x4_t(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5),vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)),idx);
 total1=udot(total1,packed,ones); weighted1=udot(weighted1,packed,weights1);
 }
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(prior).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(vaddq_u32(weighted0,weighted1)));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(total0,total1)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn dot32_tbl_tp(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/32;n%=32; if groups!=0{
 let mut x=s;
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let mut prior0=vdupq_n_u32(0); let mut prior1=vdupq_n_u32(0); let mut total0=vdupq_n_u32(0); let mut total1=vdupq_n_u32(0); let mut weighted=vdupq_n_u32(0); let ones=vdupq_n_u8(1);
 let idx=vld1q_u8([3,7,11,15,19,23,27,31,35,39,43,47,51,55,59,63].as_ptr());
 let weights0=vld1q_u8([32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17].as_ptr());
 let weights1=vld1q_u8([16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1].as_ptr());
 for _ in 0..groups { prior0=vaddq_u32(prior0,total0); prior1=vaddq_u32(prior1,total1);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vqtbl4q_u8(uint8x16x4_t(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1),vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)),idx);
 total0=udot(total0,packed,ones); weighted=udot(weighted,packed,weights0);
 let packed=vqtbl4q_u8(uint8x16x4_t(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5),vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)),idx);
 total1=udot(total1,packed,ones); weighted=udot(weighted,packed,weights1);
 }
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(vaddq_u32(prior0,prior1)).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(weighted));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(total0,total1)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn dot32_tbl_tpw(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/32;n%=32; if groups!=0{
 let mut x=s;
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let mut prior0=vdupq_n_u32(0); let mut prior1=vdupq_n_u32(0); let mut total0=vdupq_n_u32(0); let mut total1=vdupq_n_u32(0); let mut weighted0=vdupq_n_u32(0); let mut weighted1=vdupq_n_u32(0); let ones=vdupq_n_u8(1);
 let idx=vld1q_u8([3,7,11,15,19,23,27,31,35,39,43,47,51,55,59,63].as_ptr());
 let weights0=vld1q_u8([32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17].as_ptr());
 let weights1=vld1q_u8([16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1].as_ptr());
 for _ in 0..groups { prior0=vaddq_u32(prior0,total0); prior1=vaddq_u32(prior1,total1);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vqtbl4q_u8(uint8x16x4_t(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1),vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)),idx);
 total0=udot(total0,packed,ones); weighted0=udot(weighted0,packed,weights0);
 let packed=vqtbl4q_u8(uint8x16x4_t(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5),vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)),idx);
 total1=udot(total1,packed,ones); weighted1=udot(weighted1,packed,weights1);
 }
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(vaddq_u32(prior0,prior1)).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(vaddq_u32(weighted0,weighted1)));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(total0,total1)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn dot32_uzp_t(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/32;n%=32; if groups!=0{
 let mut x=s;
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let mut prior=vdupq_n_u32(0); let mut total0=vdupq_n_u32(0); let mut total1=vdupq_n_u32(0); let mut weighted=vdupq_n_u32(0); let ones=vdupq_n_u8(1);
 let weights0=vld1q_u8([32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17].as_ptr());
 let weights1=vld1q_u8([16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1].as_ptr());
 for _ in 0..groups { prior=vaddq_u32(prior,total0); prior=vaddq_u32(prior,total1);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1)),vuzp2q_u8(vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)));
 total0=udot(total0,packed,ones); weighted=udot(weighted,packed,weights0);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5)),vuzp2q_u8(vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)));
 total1=udot(total1,packed,ones); weighted=udot(weighted,packed,weights1);
 }
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(prior).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(weighted));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(total0,total1)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn dot32_uzp_w(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/32;n%=32; if groups!=0{
 let mut x=s;
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let mut prior=vdupq_n_u32(0); let mut total=vdupq_n_u32(0); let mut weighted0=vdupq_n_u32(0); let mut weighted1=vdupq_n_u32(0); let ones=vdupq_n_u8(1);
 let weights0=vld1q_u8([32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17].as_ptr());
 let weights1=vld1q_u8([16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1].as_ptr());
 for _ in 0..groups { prior=vaddq_u32(prior,total);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1)),vuzp2q_u8(vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)));
 total=udot(total,packed,ones); weighted0=udot(weighted0,packed,weights0);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5)),vuzp2q_u8(vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)));
 total=udot(total,packed,ones); weighted1=udot(weighted1,packed,weights1);
 }
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(prior).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(vaddq_u32(weighted0,weighted1)));
 a=a.wrapping_add(vaddvq_u32(total));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn dot32_uzp_tw(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/32;n%=32; if groups!=0{
 let mut x=s;
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let mut prior=vdupq_n_u32(0); let mut total0=vdupq_n_u32(0); let mut total1=vdupq_n_u32(0); let mut weighted0=vdupq_n_u32(0); let mut weighted1=vdupq_n_u32(0); let ones=vdupq_n_u8(1);
 let weights0=vld1q_u8([32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17].as_ptr());
 let weights1=vld1q_u8([16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1].as_ptr());
 for _ in 0..groups { prior=vaddq_u32(prior,total0); prior=vaddq_u32(prior,total1);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1)),vuzp2q_u8(vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)));
 total0=udot(total0,packed,ones); weighted0=udot(weighted0,packed,weights0);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5)),vuzp2q_u8(vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)));
 total1=udot(total1,packed,ones); weighted1=udot(weighted1,packed,weights1);
 }
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(prior).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(vaddq_u32(weighted0,weighted1)));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(total0,total1)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn dot32_uzp_tp(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/32;n%=32; if groups!=0{
 let mut x=s;
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let mut prior0=vdupq_n_u32(0); let mut prior1=vdupq_n_u32(0); let mut total0=vdupq_n_u32(0); let mut total1=vdupq_n_u32(0); let mut weighted=vdupq_n_u32(0); let ones=vdupq_n_u8(1);
 let weights0=vld1q_u8([32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17].as_ptr());
 let weights1=vld1q_u8([16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1].as_ptr());
 for _ in 0..groups { prior0=vaddq_u32(prior0,total0); prior1=vaddq_u32(prior1,total1);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1)),vuzp2q_u8(vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)));
 total0=udot(total0,packed,ones); weighted=udot(weighted,packed,weights0);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5)),vuzp2q_u8(vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)));
 total1=udot(total1,packed,ones); weighted=udot(weighted,packed,weights1);
 }
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(vaddq_u32(prior0,prior1)).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(weighted));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(total0,total1)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn dot32_uzp_tpw(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/32;n%=32; if groups!=0{
 let mut x=s;
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let mut prior0=vdupq_n_u32(0); let mut prior1=vdupq_n_u32(0); let mut total0=vdupq_n_u32(0); let mut total1=vdupq_n_u32(0); let mut weighted0=vdupq_n_u32(0); let mut weighted1=vdupq_n_u32(0); let ones=vdupq_n_u8(1);
 let weights0=vld1q_u8([32,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17].as_ptr());
 let weights1=vld1q_u8([16,15,14,13,12,11,10,9,8,7,6,5,4,3,2,1].as_ptr());
 for _ in 0..groups { prior0=vaddq_u32(prior0,total0); prior1=vaddq_u32(prior1,total1);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1)),vuzp2q_u8(vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)));
 total0=udot(total0,packed,ones); weighted0=udot(weighted0,packed,weights0);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5)),vuzp2q_u8(vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)));
 total1=udot(total1,packed,ones); weighted1=udot(weighted1,packed,weights1);
 }
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(vaddq_u32(prior0,prior1)).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(vaddq_u32(weighted0,weighted1)));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(total0,total1)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}
