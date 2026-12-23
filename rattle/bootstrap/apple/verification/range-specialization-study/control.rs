// SPDX-License-Identifier: LicenseRef-MITNC-1.0

#[unsafe(no_mangle)] pub extern "C" fn affine_sum(a:u32,d:u32,n:u32)->u32 {let nn=n as u64;let t=nn.wrapping_mul(nn.wrapping_sub(1))/2;n.wrapping_mul(a).wrapping_add(d.wrapping_mul((t%0x100000000) as u32))}
#[unsafe(no_mangle)] pub extern "C" fn widened(a:u32,b:u32,c:u64)->u64 {(a.wrapping_add(b) as u64).wrapping_mul(c)}
#[unsafe(no_mangle)] pub extern "C" fn widened_sub(a:u32,b:u32,c:u64)->u64 {c.wrapping_mul(a.wrapping_sub(b) as u64)}
#[unsafe(no_mangle)] pub extern "C" fn narrow_input(a:u32,b:u64)->u64 {(a as u64).wrapping_mul(b)}
#[unsafe(no_mangle)] pub extern "C" fn narrowed(a:u64,b:u32)->u32 {((a % 0x100000000) as u32).wrapping_mul(b)}
#[unsafe(no_mangle)] pub extern "C" fn branch(a:u32,b:u32,c:u64)->u64 {((if a>5 {a}else{b}) as u64).wrapping_mul(c)}
