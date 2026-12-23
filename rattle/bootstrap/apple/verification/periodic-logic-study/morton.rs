// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#[unsafe(no_mangle)] pub extern "C" fn morton(a:u32,b:u32)->u32 {
 let mut v=(a as u64 & 0xffff) | ((b as u64&0xffff)<<32);
 v=(v|(v<<8))&0x00ff00ff00ff00ff;
 v=(v|(v<<4))&0x0f0f0f0f0f0f0f0f;
 v=(v|(v<<2))&0x3333333333333333;
 v=(v|(v<<1))&0x5555555555555555;
 (v as u32)|((v>>32) as u32)<<1
}
