// SPDX-License-Identifier: LicenseRef-MITNC-1.0

#[unsafe(no_mangle)] pub extern "C" fn div8_i32(x:i32)->i32 { x / 8 }
#[unsafe(no_mangle)] pub extern "C" fn rem8_i32(x:i32)->i32 { x % 8 }
#[unsafe(no_mangle)] pub extern "C" fn div8_i64(x:i64)->i64 { x / 8 }
#[unsafe(no_mangle)] pub extern "C" fn rem8_i64(x:i64)->i64 { x % 8 }
