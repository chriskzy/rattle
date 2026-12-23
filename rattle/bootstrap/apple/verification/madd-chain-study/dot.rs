// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#[unsafe(no_mangle)] pub extern "C" fn dot32(a:u32,b:u32,c:u32,d:u32,e:u32,f:u32,g:u32,h:u32)->u32 {a.wrapping_mul(b).wrapping_add(c.wrapping_mul(d)).wrapping_add(e.wrapping_mul(f)).wrapping_add(g.wrapping_mul(h))}
#[unsafe(no_mangle)] pub extern "C" fn dot64(a:u64,b:u64,c:u64,d:u64,e:u64,f:u64,g:u64,h:u64)->u64 {a.wrapping_mul(b).wrapping_add(c.wrapping_mul(d)).wrapping_add(e.wrapping_mul(f)).wrapping_add(g.wrapping_mul(h))}
