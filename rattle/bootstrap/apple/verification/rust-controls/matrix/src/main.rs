// SPDX-License-Identifier: Apache-2.0

use std::{hint::black_box, time::Instant};
fn scalar(a: &[f32], b: &[f32], c: &mut [f32], m: usize, k: usize, n: usize) {
    for i in 0..m {
        for j in 0..n {
            let mut s = 0.0;
            for l in 0..k {
                s += a[i * k + l] * b[l * n + j];
            }
            c[i * n + j] = s;
        }
    }
}
fn tiled(a: &[f32], b: &[f32], c: &mut [f32], m: usize, k: usize, n: usize) {
    // Distinct preallocated row-major buffers with matching strides and dimensions.
    unsafe {
        matrixmultiply::sgemm(
            m,
            k,
            n,
            1.,
            a.as_ptr(),
            k as isize,
            1,
            b.as_ptr(),
            n as isize,
            1,
            0.,
            c.as_mut_ptr(),
            n as isize,
            1,
        )
    };
}
fn sample(mut f: impl FnMut(), reps: usize) -> f64 {
    let t = Instant::now();
    for _ in 0..reps {
        f();
    }
    t.elapsed().as_secs_f64() * 1e6 / (reps as f64)
}
fn main() {
    println!("m,k,n,scalar_us,packed_us,max_abs_error");
    for (m, k, n, reps) in [
        (1, 1024, 1024, 24),
        (32, 256, 1024, 12),
        (128, 256, 1024, 5),
        (31, 259, 1009, 12),
    ] {
        let mut s = 20261222u32;
        let mut value = || {
            s = s.wrapping_mul(1664525).wrapping_add(1013904223);
            ((s >> 24) as i32 - 128) as f32 / 137.0
        };
        let a: Vec<f32> = (0..m * k).map(|_| value()).collect();
        let b: Vec<f32> = (0..k * n).map(|_| value()).collect();
        let mut cs = vec![0.; m * n];
        let mut ct = cs.clone();
        scalar(&a, &b, &mut cs, m, k, n);
        tiled(&a, &b, &mut ct, m, k, n);
        let mut err = 0f64;
        for i in 0..m {
            for j in 0..n {
                let oracle = (0..k)
                    .map(|l| a[i * k + l] as f64 * b[l * n + j] as f64)
                    .sum::<f64>();
                for x in [cs[i * n + j], ct[i * n + j]] {
                    let e = (x as f64 - oracle).abs();
                    assert!(e < 0.0003, "{m},{k},{n} {i},{j}: {e}");
                    err = err.max(e);
                }
            }
        }
        let mut ts = vec![];
        let mut tt = vec![];
        for r in 0..9 {
            let mut s = || {
                sample(
                    || {
                        scalar(black_box(&a), black_box(&b), black_box(&mut cs), m, k, n);
                        black_box(&cs);
                    },
                    reps,
                )
            };
            let mut t = || {
                sample(
                    || {
                        tiled(black_box(&a), black_box(&b), black_box(&mut ct), m, k, n);
                        black_box(&ct);
                    },
                    reps,
                )
            };
            if r % 2 == 0 {
                ts.push(s());
                tt.push(t());
            } else {
                tt.push(t());
                ts.push(s());
            }
        }
        ts.sort_by(f64::total_cmp);
        tt.sort_by(f64::total_cmp);
        println!("{m},{k},{n},{:.2},{:.2},{err:.8}", ts[4], tt[4]);
    }
}
