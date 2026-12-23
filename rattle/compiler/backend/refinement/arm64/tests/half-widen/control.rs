// SPDX-License-Identifier: Apache-2.0
#![crate_type = "lib"]
use std::arch::asm;
#[no_mangle]
pub unsafe extern "C" fn rust_vector(p: *const u16, out: *mut u32) {
    asm!("ldr q0, [{p}]", "fcvtl v1.4s, v0.4h", "fcvtl2 v2.4s, v0.8h",
         "str q1, [{out}]", "str q2, [{out}, #16]",
         p=in(reg) p, out=in(reg) out,
         out("v0") _,out("v1") _,out("v2") _,options(nostack,preserves_flags));
}
#[no_mangle]
pub extern "C" fn rust_bits(u: u16) -> u32 {
    let sign = (u as u32 & 0x8000) << 16;
    let frac = u as u32 & 1023;
    let e = (u as u32 >> 10) & 31;
    match e {
        31 => sign | 0x7f800000 | (frac << 13) | if frac != 0 {0x400000} else {0},
        0 if frac == 0 => sign,
        0 => {
            let msb=31-frac.leading_zeros();
            sign | ((103+msb)<<23) | ((frac << (23-msb)) & 0x7fffff)
        },
        _ => sign | ((e+112)<<23) | (frac<<13)
    }
}
