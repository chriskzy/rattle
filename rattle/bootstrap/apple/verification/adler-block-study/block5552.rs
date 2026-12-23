// SPDX-License-Identifier: LicenseRef-MITNC-1.0
fn main() -> std::process::ExitCode {
    let mut state:u32 = std::hint::black_box(0x13579bdfu32);
    let mut a:u32=1; let mut b:u32=0;
    let mut blocks:u32=0;
    while blocks < 256u32 {
       let mut i:u32=0;
       while i < 5552u32 {
          state=wadd(wmul(state,1664525),1013904223);
          a=wadd(a,state>>24i32);
          b=wadd(b,a);
          i=i+1;
       }
       a=a%65521u32; b=b%65521u32;
       blocks=blocks+1;
    }
    if ((b<<16i32)|a)==734314223u32 {std::process::ExitCode::from(37)} else {std::process::ExitCode::from(1)}
}

#[inline(always)] fn wadd(a:u32,b:u32)->u32{a.wrapping_add(b)}
#[inline(always)] fn wmul(a:u32,b:u32)->u32{a.wrapping_mul(b)}
