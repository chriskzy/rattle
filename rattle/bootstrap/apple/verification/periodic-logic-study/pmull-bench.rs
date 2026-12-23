// SPDX-License-Identifier: LicenseRef-MITNC-1.0
use std::arch::aarch64::*;
#[unsafe(no_mangle)] #[target_feature(enable="aes")]
pub unsafe extern "C" fn morton(a:u32,b:u32)->u32 {
  let v=(a as u64&0xffff)|((b as u64&0xffff)<<32);
  let square=vmull_p64(v,v);
  (square as u32)|((square>>64) as u32)<<1
}
