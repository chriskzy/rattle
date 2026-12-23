# Apple M4 Max: Rust controls for Rattle

The Rattle engine comparison is a specific source-compiled scalar kernel,
not a Rattle-versus-Rust language score. Rust 1.91.1, arm64 native, single
thread. The Rattle baseline is fork head 3ed303593 (the scalar object path
was unmodified by the proof-search change at that head).

| Workload | Comparison | Result |
| --- | --- | --- |
| Pixel box, four packed 2×2 averages per call | Identical Rattle and Rust bit arithmetic, same out-of-line ABI | 1.57 vs 1.11 ns/call (roughly 1.4× elapsed); 42 vs 18 emitted instructions. All 131,074 scalar-oracle comparisons passed on both. |
| FP32 GEMM | Rust strided i,j,k loop vs Rust matrixmultiply 0.3.11 (single-thread AArch64 NEON, no optional threading) | Across two runs, 3–4× for 1×1024×1024 and 27–74× for the tested multi-row shapes. Both checked against f64, maximum observed absolute error 0.000028. |
| Filter, group, sum and count, a million preloaded rows | Polars core 0.46, single thread, vs fixed dense bucket arrays in Rust | ~2.04 ms vs ~2.17 ms at 256 keys; ~6.42–6.50 ms vs ~2.29 ms at 32,768 keys. Every group sum/count matched. Narrow contiguous keys intentionally favor the specialized flat implementation. |

The GEMM factor is **Rust versus Rust**, not a Rattle speed estimate. The
strided scalar loop is intentionally simple, not the strongest scalar
GEMM. The runs overlapped build activity and their scalar times vary.
Use the CSV tables as order-of-magnitude local observations rather than
a stable speed claim. Matrix timing includes the library's dispatch and
packing but excludes input generation and output allocation by the
caller; Polars timing includes mask application, grouping and result
creation, not converting input into columns. Pixel timing includes
common iteration, ABI trips and output writes.

## Constraints exposed

* The pixel object's Rattle compiler materializes shift amounts and
  repeating masks that the Rust compiler encodes as immediates; Rust
  additionally folds shifts into logical instructions. Prove and measure
  the unsigned immediate shift first, then the common logical masks.
* Both the C ABI probes here are refused by the small Apple object
  compiler: scalar f32 arguments and an input buffer reference.
  This is not a blanket absence of scalar floating point in the distinct
  Stage 0 backend. The next apples-to-apples GEMM requires a bounded
  buffer/stride ABI, FP32 math and a tiled register-resident kernel.
* The useful Polars target is not an entire engine. Start with a fused
  scan into preallocated counts and sums and make overflow, tails, and
  bounds explicit; only then add hash grouping or Arrow interoperability.
  For actual LLM serving use mistral.rs as a later Rust/Metal comparator;
  benchmark the quantized projection and weight mapping separately first.

## Rerun

Set ANTT to the built checker for Apple object builds. Run from the
directory of this README:

```sh
ASSEMBLY=1 bash check-pixels.sh
RUSTFLAGS='-C target-cpu=native' cargo run --locked --release --manifest-path matrix/Cargo.toml
POLARS_MAX_THREADS=1 RUSTFLAGS='-C target-cpu=native' cargo run --locked --release --manifest-path polars/Cargo.toml
```

The two export fixtures can be passed to the adjacent Apple
`build.sh --object macos`; at the recorded baseline, both must be
rejected with the integer/bool ABI diagnostic. Do not replace that
rejection with an unchecked foreign call.
