// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#[unsafe(no_mangle)]
pub extern "C" fn affine_formula(a:u32,d:u32,n:u32)->u32 {
    let nn=n as u64;
    let t=nn.wrapping_mul(nn.wrapping_sub(1))/2;
    n.wrapping_mul(a).wrapping_add(d.wrapping_mul((t%0x100000000) as u32))
}
#[unsafe(no_mangle)]
pub extern "C" fn affine_loop(a:u32,d:u32,n:u32)->u32 {
    let mut acc=0u32;
    let mut term=a;
    for _ in 0..n { acc=acc.wrapping_add(term); term=term.wrapping_add(d); }
    acc
}
#[unsafe(no_mangle)]
pub extern "C" fn affine_split(a:u32,d:u32,n:u32)->u32 {
    let q=n/2;
    let factor=n.wrapping_sub(1).wrapping_add(n%2);
    n.wrapping_mul(a).wrapping_add(d.wrapping_mul(q.wrapping_mul(factor)))
}
