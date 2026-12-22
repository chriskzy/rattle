// SPDX-License-Identifier: LicenseRef-MITNC-1.0
use std::hint::black_box;
use std::arch::aarch64::*;
fn main() {
    let mut state=0x98765432u32;
    let mut acc=0u32;
    for _ in 0..1_000_000 {
        let a=black_box(state);
        let v=[a,a.wrapping_add(0x12345678),a.wrapping_add(0x87654321),a.wrapping_add(0x5fe3d2c1)];
        #[cfg(raw)]
        {let lanes=v; for n in lanes {acc=acc.wrapping_add(n);}}
        #[cfg(identity)]
        unsafe {let packed=vld1q_u32(v.as_ptr());let mut lanes=[0u32;4];vst1q_u32(lanes.as_mut_ptr(),packed); for n in lanes {acc=acc.wrapping_add(n);}}
        #[cfg(cast_scalar)]
        {for n in v {acc=acc.wrapping_add((n as f32).to_bits());}}
        #[cfg(cast_neon)]
        unsafe {let x=vld1q_u32(v.as_ptr());let f=vcvtq_f32_u32(x);let u=vreinterpretq_u32_f32(f);acc=acc.wrapping_add(vaddvq_u32(u));}
        state=state.wrapping_add(0x9e3779b9);
    }
    let expected=if cfg!(any(cast_scalar,cast_neon)){0xb95b154f}else{0x8cf2ec00};
    std::process::exit(if acc==expected {37}else{1})
}
