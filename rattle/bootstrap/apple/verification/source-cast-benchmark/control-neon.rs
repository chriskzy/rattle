// SPDX-License-Identifier: LicenseRef-MITNC-1.0
use std::arch::aarch64::*;
fn main() {
    let mut state: u32 = 0x98765432;
    let mut acc: u32 = 0;
    for _ in 0..1000000 {
        let a = std::hint::black_box(state);
        let b = a.wrapping_add(0x12345678);
        let c = a.wrapping_add(0x87654321);
        let d = a.wrapping_add(0x5fe3d2c1);
        let inputs = [a,b,c,d];
        let mut bits = [0u32;4];
        unsafe { vst1q_u32(bits.as_mut_ptr(), vreinterpretq_u32_f32(vcvtq_f32_u32(vld1q_u32(inputs.as_ptr())))); }
        for x in bits { acc = acc.wrapping_add(x); }
        state = state.wrapping_add(0x9e3779b9);
    }
    std::process::exit(if acc == 0xb95b154f {37} else {1});
}
