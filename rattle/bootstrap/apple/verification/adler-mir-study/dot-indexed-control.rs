// SPDX-License-Identifier: LicenseRef-MITNC-1.0
use core::arch::{aarch64::*,asm};
#[inline(always)]
unsafe fn udot_lane<const L: u32>(mut a:uint32x4_t,b:uint8x16_t,c:uint8x16_t)->uint32x4_t{
 unsafe {asm!("udot {a:v}.4s,{b:v}.16b,{c:v}.4b[{lane}]",a=inout(vreg) a,b=in(vreg)b,c=in(vreg)c,lane=const L,options(pure,nomem,nostack,preserves_flags));}
 a
}
#[inline(always)]
fn rev(s:u32)->u32{s.wrapping_mul(0xfee058c5).wrapping_add(0x25d60fe5)}

#[unsafe(no_mangle)]
pub extern "C" fn idx32_0(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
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
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let constants=vld1q_u8([1,1,1,1,4,3,2,1,0,0,0,0,0,0,0,0].as_ptr());
 let mut t0=vdupq_n_u32(0); let mut w0=vdupq_n_u32(0);
 let mut t1=vdupq_n_u32(0); let mut w1=vdupq_n_u32(0);
 let mut p0=vdupq_n_u32(0);
 for _ in 0..groups {
 p0=vaddq_u32(p0,t0);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1)),vuzp2q_u8(vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)));
 t0=udot_lane::<0>(t0,packed,constants); w0=udot_lane::<1>(w0,packed,constants);
 p0=vaddq_u32(p0,t1);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5)),vuzp2q_u8(vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)));
 t1=udot_lane::<0>(t1,packed,constants); w1=udot_lane::<1>(w1,packed,constants);
 }
 w0=vmlaq_u32(w0,t0,vld1q_u32([28,24,20,16].as_ptr()));
 w1=vmlaq_u32(w1,t1,vld1q_u32([12,8,4,0].as_ptr()));
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(p0).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(vaddq_u32(w0,w1)));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(t0,t1)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn idx32_1(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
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
 let mul=vdupq_n_u32(666245249); let inc=vdupq_n_u32(95141024); let constants=vld1q_u8([1,1,1,1,4,3,2,1,0,0,0,0,0,0,0,0].as_ptr());
 let mut t0=vdupq_n_u32(0); let mut w0=vdupq_n_u32(0);
 let mut t1=vdupq_n_u32(0); let mut w1=vdupq_n_u32(0);
 let mut p0=vdupq_n_u32(0);
 let mut p1=vdupq_n_u32(0);
 for _ in 0..groups {
 p0=vaddq_u32(p0,t0);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1)),vuzp2q_u8(vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)));
 t0=udot_lane::<0>(t0,packed,constants); w0=udot_lane::<1>(w0,packed,constants);
 p1=vaddq_u32(p1,t1);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5)),vuzp2q_u8(vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)));
 t1=udot_lane::<0>(t1,packed,constants); w1=udot_lane::<1>(w1,packed,constants);
 }
 w0=vmlaq_u32(w0,t0,vld1q_u32([28,24,20,16].as_ptr()));
 w1=vmlaq_u32(w1,t1,vld1q_u32([12,8,4,0].as_ptr()));
 s=vgetq_lane_u32::<3>(v7);
 b=b.wrapping_add(vaddvq_u32(vaddq_u32(p0,p1)).wrapping_mul(32)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(32)).wrapping_add(vaddvq_u32(vaddq_u32(w0,w1)));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(t0,t1)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn idx40_0(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/40;n%=40; if groups!=0{
 let mut x=s;
 let mut v9=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v8=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(629287073); let inc=vdupq_n_u32(2426187848); let constants=vld1q_u8([1,1,1,1,4,3,2,1,0,0,0,0,0,0,0,0].as_ptr());
 let mut t0=vdupq_n_u32(0); let mut w0=vdupq_n_u32(0);
 let mut t1=vdupq_n_u32(0); let mut w1=vdupq_n_u32(0);
 let mut t2=vdupq_n_u32(0); let mut w2=vdupq_n_u32(0);
 let mut p0=vdupq_n_u32(0);
 for _ in 0..groups {
 p0=vaddq_u32(p0,t0);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1)),vuzp2q_u8(vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)));
 t0=udot_lane::<0>(t0,packed,constants); w0=udot_lane::<1>(w0,packed,constants);
 p0=vaddq_u32(p0,t1);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5)),vuzp2q_u8(vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)));
 t1=udot_lane::<0>(t1,packed,constants); w1=udot_lane::<1>(w1,packed,constants);
 p0=vaddq_u32(p0,t2);
 v8=vmlaq_u32(inc,v8,mul);
 v9=vmlaq_u32(inc,v9,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v8),vreinterpretq_u8_u32(v9)),vdupq_n_u8(0));
 t2=udot_lane::<0>(t2,packed,constants); w2=udot_lane::<1>(w2,packed,constants);
 }
 w0=vmlaq_u32(w0,t0,vld1q_u32([36,32,28,24].as_ptr()));
 w1=vmlaq_u32(w1,t1,vld1q_u32([20,16,12,8].as_ptr()));
 w2=vmlaq_u32(w2,t2,vld1q_u32([4,0,0,0].as_ptr()));
 s=vgetq_lane_u32::<3>(v9);
 b=b.wrapping_add(vaddvq_u32(p0).wrapping_mul(40)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(40)).wrapping_add(vaddvq_u32(vaddq_u32(vaddq_u32(w0,w1),w2)));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(vaddq_u32(t0,t1),t2)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn idx40_1(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/40;n%=40; if groups!=0{
 let mut x=s;
 let mut v9=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v8=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(629287073); let inc=vdupq_n_u32(2426187848); let constants=vld1q_u8([1,1,1,1,4,3,2,1,0,0,0,0,0,0,0,0].as_ptr());
 let mut t0=vdupq_n_u32(0); let mut w0=vdupq_n_u32(0);
 let mut t1=vdupq_n_u32(0); let mut w1=vdupq_n_u32(0);
 let mut t2=vdupq_n_u32(0); let mut w2=vdupq_n_u32(0);
 let mut p0=vdupq_n_u32(0);
 let mut p1=vdupq_n_u32(0);
 let mut p2=vdupq_n_u32(0);
 for _ in 0..groups {
 p0=vaddq_u32(p0,t0);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1)),vuzp2q_u8(vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)));
 t0=udot_lane::<0>(t0,packed,constants); w0=udot_lane::<1>(w0,packed,constants);
 p1=vaddq_u32(p1,t1);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5)),vuzp2q_u8(vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)));
 t1=udot_lane::<0>(t1,packed,constants); w1=udot_lane::<1>(w1,packed,constants);
 p2=vaddq_u32(p2,t2);
 v8=vmlaq_u32(inc,v8,mul);
 v9=vmlaq_u32(inc,v9,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v8),vreinterpretq_u8_u32(v9)),vdupq_n_u8(0));
 t2=udot_lane::<0>(t2,packed,constants); w2=udot_lane::<1>(w2,packed,constants);
 }
 w0=vmlaq_u32(w0,t0,vld1q_u32([36,32,28,24].as_ptr()));
 w1=vmlaq_u32(w1,t1,vld1q_u32([20,16,12,8].as_ptr()));
 w2=vmlaq_u32(w2,t2,vld1q_u32([4,0,0,0].as_ptr()));
 s=vgetq_lane_u32::<3>(v9);
 b=b.wrapping_add(vaddvq_u32(vaddq_u32(vaddq_u32(p0,p1),p2)).wrapping_mul(40)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(40)).wrapping_add(vaddvq_u32(vaddq_u32(vaddq_u32(w0,w1),w2)));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(vaddq_u32(t0,t1),t2)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn idx48_0(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/48;n%=48; if groups!=0{
 let mut x=s;
 let mut v11=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v10=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v9=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v8=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(3186638017); let inc=vdupq_n_u32(1855199472); let constants=vld1q_u8([1,1,1,1,4,3,2,1,0,0,0,0,0,0,0,0].as_ptr());
 let mut t0=vdupq_n_u32(0); let mut w0=vdupq_n_u32(0);
 let mut t1=vdupq_n_u32(0); let mut w1=vdupq_n_u32(0);
 let mut t2=vdupq_n_u32(0); let mut w2=vdupq_n_u32(0);
 let mut p0=vdupq_n_u32(0);
 for _ in 0..groups {
 p0=vaddq_u32(p0,t0);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1)),vuzp2q_u8(vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)));
 t0=udot_lane::<0>(t0,packed,constants); w0=udot_lane::<1>(w0,packed,constants);
 p0=vaddq_u32(p0,t1);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5)),vuzp2q_u8(vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)));
 t1=udot_lane::<0>(t1,packed,constants); w1=udot_lane::<1>(w1,packed,constants);
 p0=vaddq_u32(p0,t2);
 v8=vmlaq_u32(inc,v8,mul);
 v9=vmlaq_u32(inc,v9,mul);
 v10=vmlaq_u32(inc,v10,mul);
 v11=vmlaq_u32(inc,v11,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v8),vreinterpretq_u8_u32(v9)),vuzp2q_u8(vreinterpretq_u8_u32(v10),vreinterpretq_u8_u32(v11)));
 t2=udot_lane::<0>(t2,packed,constants); w2=udot_lane::<1>(w2,packed,constants);
 }
 w0=vmlaq_u32(w0,t0,vld1q_u32([44,40,36,32].as_ptr()));
 w1=vmlaq_u32(w1,t1,vld1q_u32([28,24,20,16].as_ptr()));
 w2=vmlaq_u32(w2,t2,vld1q_u32([12,8,4,0].as_ptr()));
 s=vgetq_lane_u32::<3>(v11);
 b=b.wrapping_add(vaddvq_u32(p0).wrapping_mul(48)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(48)).wrapping_add(vaddvq_u32(vaddq_u32(vaddq_u32(w0,w1),w2)));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(vaddq_u32(t0,t1),t2)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}

#[unsafe(no_mangle)]
pub extern "C" fn idx48_1(mut s:u32,mut a:u32,mut b:u32,mut n:u32)->u32{unsafe{
 let groups=n/48;n%=48; if groups!=0{
 let mut x=s;
 let mut v11=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v10=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v9=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v8=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v7=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v6=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v5=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v4=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v3=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v2=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v1=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mut v0=vld1q_u32([rev(rev(rev(x))),rev(rev(x)),rev(x),x].as_ptr()); x=rev(rev(rev(rev(x))));
 let mul=vdupq_n_u32(3186638017); let inc=vdupq_n_u32(1855199472); let constants=vld1q_u8([1,1,1,1,4,3,2,1,0,0,0,0,0,0,0,0].as_ptr());
 let mut t0=vdupq_n_u32(0); let mut w0=vdupq_n_u32(0);
 let mut t1=vdupq_n_u32(0); let mut w1=vdupq_n_u32(0);
 let mut t2=vdupq_n_u32(0); let mut w2=vdupq_n_u32(0);
 let mut p0=vdupq_n_u32(0);
 let mut p1=vdupq_n_u32(0);
 let mut p2=vdupq_n_u32(0);
 for _ in 0..groups {
 p0=vaddq_u32(p0,t0);
 v0=vmlaq_u32(inc,v0,mul);
 v1=vmlaq_u32(inc,v1,mul);
 v2=vmlaq_u32(inc,v2,mul);
 v3=vmlaq_u32(inc,v3,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v0),vreinterpretq_u8_u32(v1)),vuzp2q_u8(vreinterpretq_u8_u32(v2),vreinterpretq_u8_u32(v3)));
 t0=udot_lane::<0>(t0,packed,constants); w0=udot_lane::<1>(w0,packed,constants);
 p1=vaddq_u32(p1,t1);
 v4=vmlaq_u32(inc,v4,mul);
 v5=vmlaq_u32(inc,v5,mul);
 v6=vmlaq_u32(inc,v6,mul);
 v7=vmlaq_u32(inc,v7,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v4),vreinterpretq_u8_u32(v5)),vuzp2q_u8(vreinterpretq_u8_u32(v6),vreinterpretq_u8_u32(v7)));
 t1=udot_lane::<0>(t1,packed,constants); w1=udot_lane::<1>(w1,packed,constants);
 p2=vaddq_u32(p2,t2);
 v8=vmlaq_u32(inc,v8,mul);
 v9=vmlaq_u32(inc,v9,mul);
 v10=vmlaq_u32(inc,v10,mul);
 v11=vmlaq_u32(inc,v11,mul);
 let packed=vuzp2q_u8(vuzp2q_u8(vreinterpretq_u8_u32(v8),vreinterpretq_u8_u32(v9)),vuzp2q_u8(vreinterpretq_u8_u32(v10),vreinterpretq_u8_u32(v11)));
 t2=udot_lane::<0>(t2,packed,constants); w2=udot_lane::<1>(w2,packed,constants);
 }
 w0=vmlaq_u32(w0,t0,vld1q_u32([44,40,36,32].as_ptr()));
 w1=vmlaq_u32(w1,t1,vld1q_u32([28,24,20,16].as_ptr()));
 w2=vmlaq_u32(w2,t2,vld1q_u32([12,8,4,0].as_ptr()));
 s=vgetq_lane_u32::<3>(v11);
 b=b.wrapping_add(vaddvq_u32(vaddq_u32(vaddq_u32(p0,p1),p2)).wrapping_mul(48)).wrapping_add(groups.wrapping_mul(a).wrapping_mul(48)).wrapping_add(vaddvq_u32(vaddq_u32(vaddq_u32(w0,w1),w2)));
 a=a.wrapping_add(vaddvq_u32(vaddq_u32(vaddq_u32(t0,t1),t2)));
 }
 while n>0 {s=s.wrapping_mul(1664525).wrapping_add(1013904223);a=a.wrapping_add(s>>24);b=b.wrapping_add(a);n-=1;}
 b
}}
