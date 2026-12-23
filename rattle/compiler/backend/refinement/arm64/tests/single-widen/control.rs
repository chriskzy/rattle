// SPDX-License-Identifier: Apache-2.0
#![crate_type="lib"]
#[no_mangle]
pub extern "C" fn rust_widen(x:f32)->f64 {x as f64}
