// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#[no_mangle]
pub extern "C" fn rust_raw_loop(seed:u32)->u32 {
 let mut state=seed; let mut acc=0u32;
 for _ in 0..1_000_000 {let a=std::hint::black_box(state);let b=a.wrapping_add(0x12345678);let c=a.wrapping_add(0x87654321);let d=a.wrapping_add(0x5fe3d2c1);acc=acc.wrapping_add(a).wrapping_add(b).wrapping_add(c).wrapping_add(d);state=state.wrapping_add(0x9e3779b9);} acc
}
#[no_mangle]
pub extern "C" fn rust_chunk(seed:u32)->u32 {
 let mut state=seed; let mut acc=0u32;
 for _ in 0..8 {let a=std::hint::black_box(state);let b=a.wrapping_add(0x12345678);let c=a.wrapping_add(0x87654321);let d=a.wrapping_add(0x5fe3d2c1);acc=acc.wrapping_add(a).wrapping_add(b).wrapping_add(c).wrapping_add(d);state=state.wrapping_add(0x9e3779b9);} acc
}
#[no_mangle]
pub extern "C" fn rust_hoisted(seed:u32)->u32 {
 let (k1,k2,k3,step,one,bound)=(std::hint::black_box(0x12345678u32),std::hint::black_box(0x87654321u32),std::hint::black_box(0x5fe3d2c1u32),std::hint::black_box(0x9e3779b9u32),std::hint::black_box(1u32),std::hint::black_box(8u32));
 let mut state=seed;let mut acc=0u32;let mut i=0u32;
 while i<bound{let a=std::hint::black_box(state);acc=acc.wrapping_add(a).wrapping_add(a.wrapping_add(k1)).wrapping_add(a.wrapping_add(k2)).wrapping_add(a.wrapping_add(k3));state=state.wrapping_add(step);i=i.wrapping_add(one);}acc
}
#[no_mangle]
pub extern "C" fn rust_algebra(seed:u32)->u32 {
 let (k,step,one,bound)=(std::hint::black_box(0xf97d6c5au32),std::hint::black_box(0x9e3779b9u32),std::hint::black_box(1u32),std::hint::black_box(8u32));
 let mut state=seed;let mut acc=0u32;let mut i=0u32;
 while i<bound{let a=std::hint::black_box(state);acc=acc.wrapping_add(a.wrapping_mul(4).wrapping_add(k));state=state.wrapping_add(step);i=i.wrapping_add(one);}acc
}
