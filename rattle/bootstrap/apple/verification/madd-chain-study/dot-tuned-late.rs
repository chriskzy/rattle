// SPDX-License-Identifier: LicenseRef-MITNC-1.0
use std::arch::asm;
#[unsafe(no_mangle)] pub extern "C" fn dot32(a:u32,b:u32,c:u32,d:u32,e:u32,f:u32,g:u32,h:u32)->u32 {
 let o:u32; unsafe {asm!("mul w8, w2, w3","mul w9, w4, w5","madd w8, w6, w7, w8","add w8, w8, w9","madd w0, w0, w1, w8",inlateout("x0")a=>o,in("x1")b,in("x2")c,in("x3")d,in("x4")e,in("x5")f,in("x6")g,in("x7")h,lateout("x8")_,lateout("x9")_,options(pure,nomem,nostack,preserves_flags));} o
}
#[unsafe(no_mangle)] pub extern "C" fn dot64(a:u64,b:u64,c:u64,d:u64,e:u64,f:u64,g:u64,h:u64)->u64 {
 let o:u64; unsafe {asm!("mul x8, x2, x3","mul x9, x4, x5","madd x8, x6, x7, x8","add x8, x8, x9","madd x0, x0, x1, x8",inlateout("x0")a=>o,in("x1")b,in("x2")c,in("x3")d,in("x4")e,in("x5")f,in("x6")g,in("x7")h,lateout("x8")_,lateout("x9")_,options(pure,nomem,nostack,preserves_flags));} o
}
