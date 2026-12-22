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
