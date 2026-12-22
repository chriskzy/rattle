// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#[unsafe(no_mangle)] pub extern "C" fn morton(a:u32,b:u32)->u32 {let mut a=a&0xffff; let mut b=b&0xffff;a=(a|(a<<8))&0x00ff00ff;b=(b|(b<<8))&0x00ff00ff;a=(a|(a<<4))&0x0f0f0f0f;b=(b|(b<<4))&0x0f0f0f0f;a=(a|(a<<2))&0x33333333;b=(b|(b<<2))&0x33333333; a=(a|(a<<1))&0x55555555;b=(b|(b<<1))&0x55555555;a|(b<<1)}
