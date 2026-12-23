use std::hint::black_box;
fn main(){
    assert_eq!((f32::from_bits(black_box(0x00000000u32)) as f64).to_bits(),0x0000000000000000u64);
    assert_eq!((f32::from_bits(black_box(0x80000000u32)) as f64).to_bits(),0x8000000000000000u64);
    assert_eq!((f32::from_bits(black_box(0x00000001u32)) as f64).to_bits(),0x36a0000000000000u64);
    assert_eq!((f32::from_bits(black_box(0x80000001u32)) as f64).to_bits(),0xb6a0000000000000u64);
    assert_eq!((f32::from_bits(black_box(0x007fffffu32)) as f64).to_bits(),0x380fffffc0000000u64);
    assert_eq!((f32::from_bits(black_box(0x807fffffu32)) as f64).to_bits(),0xb80fffffc0000000u64);
    assert_eq!((f32::from_bits(black_box(0x00800000u32)) as f64).to_bits(),0x3810000000000000u64);
    assert_eq!((f32::from_bits(black_box(0x80800000u32)) as f64).to_bits(),0xb810000000000000u64);
    assert_eq!((f32::from_bits(black_box(0x3f800000u32)) as f64).to_bits(),0x3ff0000000000000u64);
    assert_eq!((f32::from_bits(black_box(0xbf800000u32)) as f64).to_bits(),0xbff0000000000000u64);
    assert_eq!((f32::from_bits(black_box(0x7f7fffffu32)) as f64).to_bits(),0x47efffffe0000000u64);
    assert_eq!((f32::from_bits(black_box(0xff7fffffu32)) as f64).to_bits(),0xc7efffffe0000000u64);
    assert_eq!((f32::from_bits(black_box(0x7f800000u32)) as f64).to_bits(),0x7ff0000000000000u64);
    assert_eq!((f32::from_bits(black_box(0xff800000u32)) as f64).to_bits(),0xfff0000000000000u64);
    let mut s = 0x32715467u32;
    let mut a=0u64; let mut b=0u64;
    for _ in 0..131072{
        let mut x=black_box(s);
        if x&0x7f800000==0x7f800000{x ^= 0x00800000;}
        let y=s&0x807fffff;
        a=a.wrapping_add((f32::from_bits(x) as f64).to_bits());
        b=b.wrapping_add((f32::from_bits(y) as f64).to_bits());
        s=s.wrapping_add(0x9e3779b9);
    }
    assert_eq!((a,b),(0x566b651620000000,0x821cbce180000000));
    std::process::exit(37);
}
