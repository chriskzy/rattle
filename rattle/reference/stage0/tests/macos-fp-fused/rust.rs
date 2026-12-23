// SPDX-License-Identifier: LicenseRef-MITNC-1.0
use std::hint::black_box;
fn main(){
    assert_eq!(f32::from_bits(black_box(0x3f800001u32)).mul_add(f32::from_bits(black_box(0x3f7ffffeu32)),f32::from_bits(black_box(0xbf800000u32))).to_bits(),0xa8800000u32);
    assert_eq!(f32::from_bits(black_box(0x3f800001u32)).mul_add(f32::from_bits(black_box(0x3f7fffffu32)),f32::from_bits(black_box(0xbf800000u32))).to_bits(),0x337ffffeu32);
    assert_eq!(f32::from_bits(black_box(0x7f7fffffu32)).mul_add(f32::from_bits(black_box(0x40000000u32)),f32::from_bits(black_box(0xff7fffffu32))).to_bits(),0x7f7fffffu32);
    assert_eq!(f32::from_bits(black_box(0x800000u32)).mul_add(f32::from_bits(black_box(0x3f000000u32)),f32::from_bits(black_box(0x0u32))).to_bits(),0x400000u32);
    assert_eq!(f32::from_bits(black_box(0x1u32)).mul_add(f32::from_bits(black_box(0x3f000000u32)),f32::from_bits(black_box(0x0u32))).to_bits(),0x0u32);
    assert_eq!(f32::from_bits(black_box(0x80000000u32)).mul_add(f32::from_bits(black_box(0x3f800000u32)),f32::from_bits(black_box(0x80000000u32))).to_bits(),0x80000000u32);
    assert_eq!(f32::from_bits(black_box(0x0u32)).mul_add(f32::from_bits(black_box(0x3f800000u32)),f32::from_bits(black_box(0x80000000u32))).to_bits(),0x0u32);
    assert_eq!(f32::from_bits(black_box(0x800000u32)).mul_add(f32::from_bits(black_box(0x3f7fffffu32)),f32::from_bits(black_box(0x1u32))).to_bits(),0x800000u32);
    assert_eq!(f32::from_bits(black_box(0x3f800000u32)).mul_add(f32::from_bits(black_box(0x3f800000u32)),f32::from_bits(black_box(0x1u32))).to_bits(),0x3f800000u32);
    assert_eq!(f32::from_bits(black_box(0x3f800000u32)).mul_add(f32::from_bits(black_box(0x3f800000u32)),f32::from_bits(black_box(0xbf800000u32))).to_bits(),0x0u32);
    assert_eq!(f32::from_bits(black_box(0x7f800000u32)).mul_add(f32::from_bits(black_box(0x3f800000u32)),f32::from_bits(black_box(0x3f800000u32))).to_bits(),0x7f800000u32);
    assert_eq!(f32::from_bits(black_box(0x3f800000u32)).mul_add(f32::from_bits(black_box(0x3f800000u32)),f32::from_bits(black_box(0xff800000u32))).to_bits(),0xff800000u32);
    assert_eq!(f64::from_bits(black_box(0x3ff0000000000001u64)).mul_add(f64::from_bits(black_box(0x3feffffffffffffeu64)),f64::from_bits(black_box(0xbff0000000000000u64))).to_bits(),0xb970000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x3ff0000000000001u64)).mul_add(f64::from_bits(black_box(0x3fefffffffffffffu64)),f64::from_bits(black_box(0xbff0000000000000u64))).to_bits(),0x3c9ffffffffffffeu64);
    assert_eq!(f64::from_bits(black_box(0x7fefffffffffffffu64)).mul_add(f64::from_bits(black_box(0x4000000000000000u64)),f64::from_bits(black_box(0xffefffffffffffffu64))).to_bits(),0x7fefffffffffffffu64);
    assert_eq!(f64::from_bits(black_box(0x10000000000000u64)).mul_add(f64::from_bits(black_box(0x3fe0000000000000u64)),f64::from_bits(black_box(0x0u64))).to_bits(),0x8000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x1u64)).mul_add(f64::from_bits(black_box(0x3fe0000000000000u64)),f64::from_bits(black_box(0x0u64))).to_bits(),0x0u64);
    assert_eq!(f64::from_bits(black_box(0x8000000000000000u64)).mul_add(f64::from_bits(black_box(0x3ff0000000000000u64)),f64::from_bits(black_box(0x8000000000000000u64))).to_bits(),0x8000000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x0u64)).mul_add(f64::from_bits(black_box(0x3ff0000000000000u64)),f64::from_bits(black_box(0x8000000000000000u64))).to_bits(),0x0u64);
    assert_eq!(f64::from_bits(black_box(0x10000000000000u64)).mul_add(f64::from_bits(black_box(0x3fefffffffffffffu64)),f64::from_bits(black_box(0x1u64))).to_bits(),0x10000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x3ff0000000000000u64)).mul_add(f64::from_bits(black_box(0x3ff0000000000000u64)),f64::from_bits(black_box(0x1u64))).to_bits(),0x3ff0000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x3ff0000000000000u64)).mul_add(f64::from_bits(black_box(0x3ff0000000000000u64)),f64::from_bits(black_box(0xbff0000000000000u64))).to_bits(),0x0u64);
    assert_eq!(f64::from_bits(black_box(0x7ff0000000000000u64)).mul_add(f64::from_bits(black_box(0x3ff0000000000000u64)),f64::from_bits(black_box(0x3ff0000000000000u64))).to_bits(),0x7ff0000000000000u64);
    assert_eq!(f64::from_bits(black_box(0x3ff0000000000000u64)).mul_add(f64::from_bits(black_box(0x3ff0000000000000u64)),f64::from_bits(black_box(0xfff0000000000000u64))).to_bits(),0xfff0000000000000u64);
    let (mut sa,mut sb,mut sc) = (0x32715467b9ac0d31u64,0x6642ce7df1930a85u64,0xfbcde723ab13882cu64);
    let (mut sum0,mut sum1)=(0u32,0u64);
    for _ in 0..131072{
        let (a,b,c)=(black_box(sa),black_box(sb),black_box(sc));
        sum0=sum0.wrapping_add(f32::from_bits(a as u32&0xff7fffff).mul_add(f32::from_bits(b as u32&0xff7fffff),f32::from_bits(c as u32&0xff7fffff)).to_bits());
        sum1=sum1.wrapping_add(f64::from_bits(a&0xffefffffffffffff).mul_add(f64::from_bits(b&0xffefffffffffffff),f64::from_bits(c&0xffefffffffffffff)).to_bits());
        sa=sa.wrapping_add(0x9e3779b97f4a7c15);
        sb=sb.wrapping_add(0xd1b54a32d192ed03);
        sc=sc.wrapping_add(0x94d049bb133111eb);
    }
    assert_eq!((sum0,sum1),(0x4186a96a,0x11621742b2c710f2));
    std::process::exit(37);
}
