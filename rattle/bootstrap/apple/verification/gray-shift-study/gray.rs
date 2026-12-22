// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#[unsafe(no_mangle)] pub extern "C" fn gray_loop(mut x:u32)->u32{let mut v=0;while x!=0{v^=x;x>>=1;}v}
#[unsafe(no_mangle)] pub extern "C" fn gray_fixed(mut x:u32)->u32{let mut v=0;for _ in 0..32 {v^=x;x>>=1;}v}
#[unsafe(no_mangle)] pub extern "C" fn gray_fast(mut x:u32)->u32 {x ^= x>>1;x ^= x>>2;x ^= x>>4;x ^= x>>8;x ^= x>>16;x}
#[unsafe(no_mangle)] #[target_feature(enable="aes")]
pub unsafe extern "C" fn gray_pmull(x:u32)->u32 { (std::arch::aarch64::vmull_p64(x as u64,0xffffffff) >>31) as u32}
