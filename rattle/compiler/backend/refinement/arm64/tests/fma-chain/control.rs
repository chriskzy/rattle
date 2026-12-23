// SPDX-License-Identifier: Apache-2.0
#![crate_type="lib"]
#[no_mangle] pub unsafe extern "C" fn rust_chain_s(a:f32,b:f32,c:f32,d:f32,e:f32,out:*mut f32)->f32{
 let t=a.mul_add(b,c); unsafe{out.write(t)} let u=d.mul_add(e,t); unsafe{out.add(1).write(u)} u
}
#[no_mangle] pub unsafe extern "C" fn rust_chain_d(a:f64,b:f64,c:f64,d:f64,e:f64,out:*mut f64)->f64{
 let t=a.mul_add(b,c); unsafe{out.write(t)} let u=d.mul_add(e,t); unsafe{out.add(1).write(u)} u
}
