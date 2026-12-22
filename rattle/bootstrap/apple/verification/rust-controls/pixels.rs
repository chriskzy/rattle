// SPDX-License-Identifier: Apache-2.0

use std::{hint::black_box, time::Instant};
extern "C" {
    fn box2x2_compact(a: u64, b: u64) -> u64;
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
        assert_eq!(unsafe { box2x2_compact(x, y) }, expected);
    }
    let mut out = vec![0; a.len()];
    let mut r = vec![];
    let mut u = vec![];
    for i in 0..17 {
        if i % 2 == 0 {
            r.push(run(rust_box, &a, &mut out));
            u.push(run(box2x2_compact, &a, &mut out));
        } else {
            u.push(run(box2x2_compact, &a, &mut out));
            r.push(run(rust_box, &a, &mut out));
        }
    }
    r.sort_by(f64::total_cmp);
    u.sort_by(f64::total_cmp);
    println!(
        "oracle_pairs,rust_ns,rattle_ns,rust_min_ns,rattle_min_ns\n{},{:.3},{:.3},{:.3},{:.3}",
        a.len(),
        r[8],
        u[8],
        r[0],
        u[0]
    );
}
