// SPDX-License-Identifier: Apache-2.0
#![crate_type="lib"]
#[no_mangle] pub extern "C" fn rust_root_s(x:f32)->f32{x.sqrt()}
#[no_mangle] pub extern "C" fn rust_root_d(x:f64)->f64{x.sqrt()}
