// SPDX-License-Identifier: Apache-2.0
#![crate_type="lib"]
#[no_mangle] pub extern "C" fn rust_fused_s(a:f32,b:f32,c:f32)->f32{a.mul_add(b,c)}
#[no_mangle] pub extern "C" fn rust_fused_d(a:f64,b:f64,c:f64)->f64{a.mul_add(b,c)}
