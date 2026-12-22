// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#![crate_type="lib"]
use std::arch::aarch64::*;
#[inline(always)]
unsafe fn dot(mut acc:int32x4_t,x:int8x16_t,y:int8x16_t)->int32x4_t {
    std::arch::asm!("sdot {acc:v}.4s, {x:v}.16b, {y:v}.16b",
       acc=inout(vreg) acc,x=in(vreg) x,y=in(vreg) y,options(pure,nomem,nostack));acc
}
#[no_mangle]
pub unsafe extern "C" fn rust_tile(a:*const i8,b:*const i8,out:*mut i32){
    let zero=vdupq_n_s32(0);
    let p0=dot(zero,vld1q_s8(a),vld1q_s8(b));
    let p1=dot(zero,vld1q_s8(a.add(16)),vld1q_s8(b.add(16)));
    let p2=dot(zero,vld1q_s8(a.add(32)),vld1q_s8(b.add(32)));
    let p3=dot(zero,vld1q_s8(a.add(48)),vld1q_s8(b.add(48)));
    vst1q_s32(out,vaddq_s32(vaddq_s32(p0,p1),vaddq_s32(p2,p3)));
}
#[no_mangle]
pub unsafe extern "C" fn rust_serial(a:*const i8,b:*const i8,out:*mut i32){
    let mut acc=vdupq_n_s32(0);
    for i in 0..4 {acc=dot(acc,vld1q_s8(a.add(16*i)),vld1q_s8(b.add(16*i)));}
    vst1q_s32(out,acc);
}
