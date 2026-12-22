// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#[unsafe(no_mangle)] pub extern "C" fn madd32(a:u32,b:u32,c:u32)->u32 { a.wrapping_mul(b).wrapping_add(c) }
#[unsafe(no_mangle)] pub extern "C" fn madd32_rev(a:u32,b:u32,c:u32)->u32 { c.wrapping_add(a.wrapping_mul(b)) }
#[unsafe(no_mangle)] pub extern "C" fn madd64(a:u64,b:u64,c:u64)->u64 { a.wrapping_mul(b).wrapping_add(c) }
#[unsafe(no_mangle)] pub extern "C" fn madd64_rev(a:u64,b:u64,c:u64)->u64 { c.wrapping_add(a.wrapping_mul(b)) }
#[unsafe(no_mangle)] pub extern "C" fn msub32(a:u32,b:u32,c:u32)->u32 { c.wrapping_sub(a.wrapping_mul(b)) }
#[unsafe(no_mangle)] pub extern "C" fn msub64(a:u64,b:u64,c:u64)->u64 { c.wrapping_sub(a.wrapping_mul(b)) }
