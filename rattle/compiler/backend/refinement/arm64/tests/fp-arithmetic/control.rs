// SPDX-License-Identifier: Apache-2.0
#![crate_type="lib"]
#[no_mangle] pub extern "C" fn rust_add_s(a:f32,b:f32)->f32{a+b}
#[no_mangle] pub extern "C" fn rust_sub_s(a:f32,b:f32)->f32{a-b}
#[no_mangle] pub extern "C" fn rust_mul_s(a:f32,b:f32)->f32{a*b}
#[no_mangle] pub extern "C" fn rust_add_d(a:f64,b:f64)->f64{a+b}
#[no_mangle] pub extern "C" fn rust_sub_d(a:f64,b:f64)->f64{a-b}
#[no_mangle] pub extern "C" fn rust_mul_d(a:f64,b:f64)->f64{a*b}
#[no_mangle] pub extern "C" fn rust_div_s(a:f32,b:f32)->f32{a/b}
#[no_mangle] pub extern "C" fn rust_div_d(a:f64,b:f64)->f64{a/b}
