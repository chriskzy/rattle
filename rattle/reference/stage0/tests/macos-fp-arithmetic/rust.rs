// SPDX-License-Identifier: LicenseRef-MITNC-1.0
use std::hint::black_box;
fn main(){
    assert_eq!((f32::from_bits(black_box(0x3f800000u32)) + f32::from_bits(black_box(0x33800000u32))).to_bits(),0x3f800000u32);
    assert_eq!((f32::from_bits(black_box(0x3f800000u32)) - f32::from_bits(black_box(0x3f800000u32))).to_bits(),0x0u32);
    assert_eq!((f32::from_bits(black_box(0x80000000u32)) + f32::from_bits(black_box(0x80000000u32))).to_bits(),0x80000000u32);
    assert_eq!((f32::from_bits(black_box(0x800000u32)) * f32::from_bits(black_box(0x3f7fffffu32))).to_bits(),0x800000u32);
    assert_eq!((f32::from_bits(black_box(0x800000u32)) * f32::from_bits(black_box(0x3f000000u32))).to_bits(),0x400000u32);
    assert_eq!((f32::from_bits(black_box(0x7f7fffffu32)) * f32::from_bits(black_box(0x40000000u32))).to_bits(),0x7f800000u32);
    assert_eq!((f32::from_bits(black_box(0x1u32)) + f32::from_bits(black_box(0x1u32))).to_bits(),0x2u32);
    assert_eq!((f32::from_bits(black_box(0x7f800000u32)) - f32::from_bits(black_box(0x3f800000u32))).to_bits(),0x7f800000u32);
    assert_eq!((f64::from_bits(black_box(0x3ff0000000000000u64)) + f64::from_bits(black_box(0x3ca0000000000000u64))).to_bits(),0x3ff0000000000000u64);
    assert_eq!((f64::from_bits(black_box(0x3ff0000000000000u64)) - f64::from_bits(black_box(0x3ff0000000000000u64))).to_bits(),0x0u64);
    assert_eq!((f64::from_bits(black_box(0x8000000000000000u64)) + f64::from_bits(black_box(0x8000000000000000u64))).to_bits(),0x8000000000000000u64);
    assert_eq!((f64::from_bits(black_box(0x10000000000000u64)) * f64::from_bits(black_box(0x3fefffffffffffffu64))).to_bits(),0x10000000000000u64);
    assert_eq!((f64::from_bits(black_box(0x10000000000000u64)) * f64::from_bits(black_box(0x3fe0000000000000u64))).to_bits(),0x8000000000000u64);
    assert_eq!((f64::from_bits(black_box(0x7fefffffffffffffu64)) * f64::from_bits(black_box(0x4000000000000000u64))).to_bits(),0x7ff0000000000000u64);
    assert_eq!((f64::from_bits(black_box(0x1u64)) + f64::from_bits(black_box(0x1u64))).to_bits(),0x2u64);
    assert_eq!((f64::from_bits(black_box(0x7ff0000000000000u64)) - f64::from_bits(black_box(0x3ff0000000000000u64))).to_bits(),0x7ff0000000000000u64);
    let mut a=0x32715467b9ac0d31u64;
    let mut b=0x6642ce7df1930a85u64;
    let mut acc32_0=0u32;
    let mut acc32_1=0u32;
    let mut acc32_2=0u32;
    let mut acc64_0=0u64;
    let mut acc64_1=0u64;
    let mut acc64_2=0u64;
    for _ in 0..32768 {
        let x=black_box(a);let y=black_box(b);
        let fx32=f32::from_bits(x as u32 & 0xff7fffff);
        let fy32=f32::from_bits(y as u32 & 0xff7fffff);
        let fx64=f64::from_bits(x & 0xffefffffffffffff);
        let fy64=f64::from_bits(y & 0xffefffffffffffff);
        acc32_0=acc32_0.wrapping_add((fx32 + fy32).to_bits());
        acc32_1=acc32_1.wrapping_add((fx32 - fy32).to_bits());
        acc32_2=acc32_2.wrapping_add((fx32 * fy32).to_bits());
        acc64_0=acc64_0.wrapping_add((fx64 + fy64).to_bits());
        acc64_1=acc64_1.wrapping_add((fx64 - fy64).to_bits());
        acc64_2=acc64_2.wrapping_add((fx64 * fy64).to_bits());
        a=a.wrapping_add(0x9e3779b97f4a7c15);
        b=b.wrapping_add(0xd1b54a32d192ed03);
    }
    assert_eq!(acc32_0,0x4e3df64bu32);
    assert_eq!(acc32_1,0x506daba7u32);
    assert_eq!(acc32_2,0x3b962b34u32);
    assert_eq!(acc64_0,0x1408d652c366c651u64);
    assert_eq!(acc64_1,0x15a48de93b76d2a5u64);
    assert_eq!(acc64_2,0xd548272f10bac2fu64);
    std::process::exit(37);
}
