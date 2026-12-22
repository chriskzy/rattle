// SPDX-License-Identifier: Apache-2.0
#![crate_type="lib"]
macro_rules! convert { ($name:ident,$int:ty,$f:ty) => { #[no_mangle] pub extern "C" fn $name(x:$int)->$f {x as $f} }; }
convert!(rust_i32_f32,i32,f32); convert!(rust_i32_f64,i32,f64);
convert!(rust_u32_f32,u32,f32); convert!(rust_u32_f64,u32,f64);
convert!(rust_i64_f32,i64,f32); convert!(rust_i64_f64,i64,f64);
convert!(rust_u64_f32,u64,f32); convert!(rust_u64_f64,u64,f64);
