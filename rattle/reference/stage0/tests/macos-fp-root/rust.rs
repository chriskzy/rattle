// SPDX-License-Identifier: LicenseRef-MITNC-1.0
use std::hint::black_box;
fn main(){
    assert_eq!(f32::from_bits(black_box(0x0u32)).sqrt().to_bits(),0x0u32);
    assert_eq!(f32::from_bits(black_box(0x80000000u32)).sqrt().to_bits(),0x80000000u32);
    assert_eq!(f32::from_bits(black_box(0x1u32)).sqrt().to_bits(),0x1a3504f3u32);
    assert_eq!(f32::from_bits(black_box(0x7fffffu32)).sqrt().to_bits(),0x1fffffffu32);
    assert_eq!(f32::from_bits(black_box(0x800000u32)).sqrt().to_bits(),0x20000000u32);
    assert_eq!(f32::from_bits(black_box(0x800001u32)).sqrt().to_bits(),0x20000000u32);
    assert_eq!(f32::from_bits(black_box(0x3f800000u32)).sqrt().to_bits(),0x3f800000u32);
    assert_eq!(f32::from_bits(black_box(0x3f800001u32)).sqrt().to_bits(),0x3f800000u32);
    assert_eq!(f32::from_bits(black_box(0x40000000u32)).sqrt().to_bits(),0x3fb504f3u32);
    assert_eq!(f32::from_bits(black_box(0x40800000u32)).sqrt().to_bits(),0x40000000u32);
    assert_eq!(f32::from_bits(black_box(0x7f7fffffu32)).sqrt().to_bits(),0x5f7fffffu32);
    assert_eq!(f32::from_bits(black_box(0x7f800000u32)).sqrt().to_bits(),0x7f800000u32);
    assert_eq!(f64::from_bits(black_box(0x0u64)).sqrt().to_bits(),0x0u64);
    assert_eq!(f64::from_bits(black_box(0x8000000000000000u64)).sqrt().to_bits(),0x8000000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x1u64)).sqrt().to_bits(),0x1e60000000000000u64);
    assert_eq!(f64::from_bits(black_box(0xfffffffffffffu64)).sqrt().to_bits(),0x1fffffffffffffffu64);
    assert_eq!(f64::from_bits(black_box(0x10000000000000u64)).sqrt().to_bits(),0x2000000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x10000000000001u64)).sqrt().to_bits(),0x2000000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x3ff0000000000000u64)).sqrt().to_bits(),0x3ff0000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x3ff0000000000001u64)).sqrt().to_bits(),0x3ff0000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x4000000000000000u64)).sqrt().to_bits(),0x3ff6a09e667f3bcdu64);
    assert_eq!(f64::from_bits(black_box(0x4010000000000000u64)).sqrt().to_bits(),0x4000000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x7fefffffffffffffu64)).sqrt().to_bits(),0x5fefffffffffffffu64);
    assert_eq!(f64::from_bits(black_box(0x7ff0000000000000u64)).sqrt().to_bits(),0x7ff0000000000000u64);
    let mut s = 0x32715467b9ac0d31u64;
    let mut a=0u32; let mut b=0u64;
    for _ in 0..131072{
        let x=black_box(s);
        a=a.wrapping_add(f32::from_bits(x as u32&0x7f7fffff).sqrt().to_bits());
        b=b.wrapping_add(f64::from_bits(x&0x7fefffffffffffff).sqrt().to_bits());
        s=s.wrapping_add(0x9e3779b97f4a7c15);
    }
    assert_eq!((a,b),(0x1f6289b0,0x3cbf6ec030a91594));
    std::process::exit(37);
}
