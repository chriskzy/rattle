// SPDX-License-Identifier: Apache-2.0
#![crate_type="lib"]
#[no_mangle] pub extern "C" fn rust_narrow(a:f64)->f32{a as f32}
