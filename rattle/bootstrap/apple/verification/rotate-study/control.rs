// SPDX-License-Identifier: LicenseRef-MITNC-1.0

#[unsafe(no_mangle)] pub extern "C" fn rr32(x:u32)->u32 { x.rotate_right(7) }
#[unsafe(no_mangle)] pub extern "C" fn rl32(x:u32)->u32 { x.rotate_left(13) }
#[unsafe(no_mangle)] pub extern "C" fn rr64(x:u64)->u64 { x.rotate_right(17) }
#[unsafe(no_mangle)] pub extern "C" fn rl64(x:u64)->u64 { x.rotate_left(27) }
#[unsafe(no_mangle)] pub extern "C" fn rr8(x:u8)->u8 { x.rotate_right(3) }
#[unsafe(no_mangle)] pub extern "C" fn rl16(x:u16)->u16 { x.rotate_left(5) }
