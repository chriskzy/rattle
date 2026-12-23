// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#[no_mangle] pub extern "C" fn add32(x:u32)->u32{x.wrapping_add(4095)}
#[no_mangle] pub extern "C" fn sub32(x:u32)->u32{x.wrapping_sub(4095)}
#[no_mangle] pub extern "C" fn mul32(x:u32)->u32{x.wrapping_mul(0x80000000)}
#[no_mangle] pub extern "C" fn add64(x:u64)->u64{x.wrapping_add(1)}
#[no_mangle] pub extern "C" fn sub64(x:u64)->u64{x.wrapping_sub(1)}
#[no_mangle] pub extern "C" fn mul64(x:u64)->u64{x.wrapping_mul(0x8000000000000000)}
