// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#![crate_type="lib"]
#[no_mangle] pub unsafe extern "C" fn rust_frame_s(p:*mut u8) {
 let load=|off:usize| unsafe{(p.add(off) as *const f32).read()};
 let (a,b,c,d,e)=(load(56),load(48),load(40),load(24),load(16));
 let t=a.mul_add(b,c); unsafe{(p.add(32) as *mut f32).write(t)}
 let u=d.mul_add(e,t); unsafe{(p.add(8) as *mut f32).write(u)}
}
#[no_mangle] pub unsafe extern "C" fn rust_frame_d(p:*mut u8) {
 let load=|off:usize| unsafe{(p.add(off) as *const f64).read()};
 let (a,b,c,d,e)=(load(56),load(48),load(40),load(24),load(16));
 let t=a.mul_add(b,c); unsafe{(p.add(32) as *mut f64).write(t)}
 let u=d.mul_add(e,t); unsafe{(p.add(8) as *mut f64).write(u)}
}
