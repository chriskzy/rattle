// SPDX-License-Identifier: Apache-2.0

use polars_core::prelude::*;
use std::{hint::black_box, time::Instant};
#[allow(deprecated)]
fn group(df: &DataFrame, mask: &BooleanChunked) -> PolarsResult<DataFrame> {
    df.filter(mask)?
        .group_by(["key"])?
        .select(["value", "n"])
        .sum()
}
fn flat(key: &[u32], v: &[i64], valid: &[bool], nkeys: usize) -> (Vec<i64>, Vec<i64>) {
    let (mut sums, mut counts) = (vec![0; nkeys], vec![0; nkeys]);
    for ((&k, &v), &valid) in key.iter().zip(v).zip(valid) {
        if valid {
            sums[k as usize] += v;
            counts[k as usize] += 1;
        }
    }
    (sums, counts)
}
fn main() -> PolarsResult<()> {
    println!("rows,keys,matched,flat_ms,polars_ms");
    for (rows, keys) in [(1_000_000, 256), (1_000_000, 32768)] {
        let mut s = 20261222u32;
        let mut next = || {
            s = s.wrapping_mul(1664525).wrapping_add(1013904223);
            s ^ (s >> 15)
        };
        let key: Vec<u32> = (0..rows).map(|_| next() % (keys as u32)).collect();
        let val: Vec<i64> = (0..rows).map(|_| (next() % 2001) as i64 - 1000).collect();
        let flags: Vec<bool> = (0..rows).map(|_| next() % 8 < 3).collect();
        let cols = df!("key"=>&key,"value"=>&val,"n"=>vec![1i64;rows])?;
        let mask = BooleanChunked::from_slice("mask".into(), &flags);
        let expected = flat(&key, &val, &flags, keys);
        let obtained = group(&cols, &mask)?;
        let mut seen = vec![false; keys];
        for ((k, v), n) in obtained
            .column("key")?
            .u32()?
            .into_no_null_iter()
            .zip(obtained.column("value_sum")?.i64()?.into_no_null_iter())
            .zip(obtained.column("n_sum")?.i64()?.into_no_null_iter())
        {
            let k = k as usize;
            assert!(!seen[k] && n > 0);
            seen[k] = true;
            assert_eq!((v, n), (expected.0[k], expected.1[k]));
        }
        for k in 0..keys {
            assert_eq!(seen[k], expected.1[k] > 0);
        }
        let mut a = vec![];
        let mut b = vec![];
        for i in 0..13 {
            let scalar = || {
                let t = Instant::now();
                black_box(flat(black_box(&key), &val, &flags, keys));
                t.elapsed().as_secs_f64() * 1000.
            };
            let polars = || -> PolarsResult<f64> {
                let t = Instant::now();
                black_box(group(black_box(&cols), &mask)?);
                Ok(t.elapsed().as_secs_f64() * 1000.)
            };
            if i % 2 == 0 {
                a.push(scalar());
                b.push(polars()?);
            } else {
                b.push(polars()?);
                a.push(scalar());
            }
        }
        a.sort_by(f64::total_cmp);
        b.sort_by(f64::total_cmp);
        println!(
            "{rows},{keys},{},{:.3},{:.3}",
            expected.1.iter().sum::<i64>(),
            a[6],
            b[6]
        );
    }
    Ok(())
}
