// SPDX-License-Identifier: LicenseRef-MITNC-1.0
use std::hint::black_box;
fn main(){
    assert_eq!((f64::from_bits(black_box(0x0000000000000000u64)) as f32).to_bits(),0x00000000u32);
    assert_eq!((f64::from_bits(black_box(0x0000000000000001u64)) as f32).to_bits(),0x00000000u32);
    assert_eq!((f64::from_bits(black_box(0x8000000000000000u64)) as f32).to_bits(),0x80000000u32);
    assert_eq!((f64::from_bits(black_box(0x8000000000000001u64)) as f32).to_bits(),0x80000000u32);
    assert_eq!((f64::from_bits(black_box(0x3690000000000000u64)) as f32).to_bits(),0x00000000u32);
    assert_eq!((f64::from_bits(black_box(0x3690000000000001u64)) as f32).to_bits(),0x00000001u32);
    assert_eq!((f64::from_bits(black_box(0x36a0000000000000u64)) as f32).to_bits(),0x00000001u32);
    assert_eq!((f64::from_bits(black_box(0x380fffffe0000000u64)) as f32).to_bits(),0x00800000u32);
    assert_eq!((f64::from_bits(black_box(0x3810000000000000u64)) as f32).to_bits(),0x00800000u32);
    assert_eq!((f64::from_bits(black_box(0x380ffffff0000000u64)) as f32).to_bits(),0x00800000u32);
    assert_eq!((f64::from_bits(black_box(0x3ff0000010000000u64)) as f32).to_bits(),0x3f800000u32);
    assert_eq!((f64::from_bits(black_box(0x3ff0000010000001u64)) as f32).to_bits(),0x3f800001u32);
    assert_eq!((f64::from_bits(black_box(0x3ff0000030000000u64)) as f32).to_bits(),0x3f800002u32);
    assert_eq!((f64::from_bits(black_box(0x3ff0000030000001u64)) as f32).to_bits(),0x3f800002u32);
    assert_eq!((f64::from_bits(black_box(0x47efffffe0000000u64)) as f32).to_bits(),0x7f7fffffu32);
    assert_eq!((f64::from_bits(black_box(0x47effffff0000000u64)) as f32).to_bits(),0x7f800000u32);
    assert_eq!((f64::from_bits(black_box(0x7fefffffffffffffu64)) as f32).to_bits(),0x7f800000u32);
    assert_eq!((f64::from_bits(black_box(0x7ff0000000000000u64)) as f32).to_bits(),0x7f800000u32);
    assert_eq!((f64::from_bits(black_box(0xfff0000000000000u64)) as f32).to_bits(),0xff800000u32);
    assert_eq!((f64::from_bits(black_box(0x800fffffffffffffu64)) as f32).to_bits(),0x80000000u32);
    let mut s = 0x32715467b9ac0d31u64;
    let mut a=0u32; let mut b=0u32;
    for _ in 0..131072{
        let mut x=black_box(s);
        if x&0x7ff0000000000000==0x7ff0000000000000{x ^= 0x0010000000000000;}
        let y=(s&0x800fffffffffffff)|(((s&255)+896)<<52);
        a=a.wrapping_add((f64::from_bits(x) as f32).to_bits());
        b=b.wrapping_add((f64::from_bits(y) as f32).to_bits());
        s=s.wrapping_add(0x9e3779b97f4a7c15);
    }
    assert_eq!((a,b),(0x5413f2cf,0xc1587307));
    std::process::exit(37);
}
