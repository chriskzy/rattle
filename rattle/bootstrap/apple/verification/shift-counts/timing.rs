// SPDX-License-Identifier: Apache-2.0

use std::ffi::{c_char, c_void, CString};
use std::{hint::black_box, time::Instant};
type Kernel = unsafe extern "C" fn(u64, u64) -> u64;
extern "C" {
    fn dlopen(path: *const c_char, flags: i32) -> *mut c_void;
    fn dlsym(handle: *mut c_void, name: *const c_char) -> *mut c_void;
}
fn load(path: &str) -> Kernel {
    let path = CString::new(path).unwrap();
    // Both libraries contain the same C-ABI symbol; look them up on distinct handles.
    let file = unsafe { dlopen(path.as_ptr(), 2) }; // RTLD_NOW
    assert!(!file.is_null());
    let sym = unsafe { dlsym(file, c"box2x2_compact".as_ptr()) };
    assert!(!sym.is_null());
    unsafe { std::mem::transmute(sym) }
}
#[inline(never)]
extern "C" fn rust_box(a: u64, b: u64) -> u64 {
    let m = 0x00ff00ff00ff00ffu64;
    let q = (((a & m) + ((a >> 8) & m) + (b & m) + ((b >> 8) & m) + 0x0002000200020002) >> 2) & m;
    let p = (q | (q >> 8)) & 0x0000ffff0000ffff;
    (p | (p >> 16)) & 0xffffffff
}
fn oracle(a: u64, b: u64) -> u64 {
    let a = a.to_le_bytes();
    let b = b.to_le_bytes();
    (0..4)
        .map(|i| {
            ((a[2 * i] as u64 + a[2 * i + 1] as u64 + b[2 * i] as u64 + b[2 * i + 1] as u64 + 2)
                / 4)
                << (8 * i)
        })
        .sum()
}
fn run(f: unsafe extern "C" fn(u64, u64) -> u64, a: &[(u64, u64)], out: &mut [u64]) -> f64 {
    let f = black_box(f);
    let t = Instant::now();
    for _ in 0..16 {
        for (&(x, y), z) in a.iter().zip(out.iter_mut()) {
            *z = unsafe { f(x, y) };
        }
        black_box(&out);
    }
    t.elapsed().as_secs_f64() * 1e9 / (16 * a.len()) as f64
}
fn main() {
    let before = load("./shift-before.dylib");
    let after = load("./shift-after.dylib");
    assert_ne!(before as usize, after as usize);
    let mut s = 20261222u64;
    let mut next = || {
        s = s
            .wrapping_mul(6364136223846793005)
            .wrapping_add(1442695040888963407);
        s ^ (s >> 31)
    };
    let a: Vec<_> = (0..131071)
        .map(|_| (next(), next()))
        .chain([(0, 0), (u64::MAX, u64::MAX), (0, u64::MAX)])
        .collect();
    for &(x, y) in &a {
        let expected = oracle(x, y);
        assert_eq!(rust_box(x, y), expected);
        assert_eq!(unsafe { before(x, y) }, expected);
        assert_eq!(unsafe { after(x, y) }, expected);
    }
    let mut out = vec![0; a.len()];
    let (mut old, mut new, mut rust) = (vec![], vec![], vec![]);
    for i in 0..24 {
        let (mut old_t, mut new_t, mut rust_t) = (0., 0., 0.);
        let mut timed = [
            (before, &mut old_t),
            (after, &mut new_t),
            (rust_box as Kernel, &mut rust_t),
        ];
        timed.rotate_left(i % 3);
        if i % 2 == 0 {
            timed.swap(0, 1);
        }
        for (f, sample) in timed {
            *sample = run(f, &a, &mut out);
        }
        old.push(old_t);
        new.push(new_t);
        rust.push(rust_t);
    }
    for a in [&mut old, &mut new, &mut rust] {
        a.sort_by(f64::total_cmp);
    }
    println!(
        "{},{:.4},{:.4},{:.4}",
        a.len(),
        (old[11] + old[12]) / 2.,
        (new[11] + new[12]) / 2.,
        (rust[11] + rust[12]) / 2.
    );
}
