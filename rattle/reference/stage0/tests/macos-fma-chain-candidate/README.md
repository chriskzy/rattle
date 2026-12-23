# FMA-chain residency and compact common-base frame study (candidate only)

## Scope and correctness

Source candidate accepts exactly two consecutive explicit strict `mul_add`
assignments with three scalar copy operands, where the second addend is the
first destination. Both assignments must pass the existing typed,
non-overlapping destination-home recognizer. The first output store remains
observable; second multiplicands read memory *after* that store, so an
operand may also refer to that first output. No FMA reassociation,
contraction, approximate reciprocal, FPCR changes or erased writes.

The simple resident tail retains V0 rather than loading the just-stored
addend and needs one fewer address computation and load (72→64 bytes of
compiler-shaped code for the fixture). The compact candidate additionally
uses one common frame-base LEA and scaled unsigned SIMD offsets. All seven
depth differences must be aligned to the common float width and fit the
12-bit scaled offset; out-of-range, misaligned and negative cases reject
the candidate. No unsupported SIMD unscaled-offset encoding is used.
The compact fixture is 40 bytes, 10 actual instructions versus 18 baseline
(44.4% fewer). It retains both stores.

Formal modules prove decoded two-FMA register/spill sequence execution and
equivalence for arbitrary Cpu states with valid rights (22/0/0), source
pair recognition (including equal format/producer-home relation),
conditional frame-resident tail execution and equivalence, exact guarded
common-base addressing, the full compact data sequence under read/write
rights, equality to reference sequential home writes, and equality of
cumulative FPSR to two exact reference FMAs (32/0/0 cold final). The static
emission fixture checks 29 declarations, zero rejects/holes; it derives
actual compiler code bytes via bytes_of, not manually authored candidate
assembly. Wrapper merely establishes and restores x29. The low-register
test uses checked encode/decode instruction leaves.

**Not selected by the body compiler yet.** Remaining integration is a
body-level continuation proof carrying intermediate local ownership,
source evaluation/fault cases and Ready at the next statement, plus
position accounting for fused adjacent statements and full signed-source
regression. No supported source path is replaced, nor is any of this
benchmarked as a signed full compiler program.

## Numerical evidence

Register-pair test: 84,058 independent exact integer-oracle two-FMA inputs,
252,174 native comparisons (baseline, resident, Rust) of both stored
outputs, returned value, cumulative FPSR and canaries. Frame candidate
test: 336,232 full 80-byte memory-image and FPSR comparisons across
84,058 raw edge/random chains and four actual implementations: baseline
source-shaped frame bytes, simple resident bytes, compact frame bytes,
optimized Rust. Includes signalling NaNs, zero*infinity, overflow and
underflow, signed zeros, ties and exact cancellation. All passed.
Register test reports 11 checked encoder declarations, no rejects/holes.

## M4 Max benchmark (ns per chain, lower better)

15 rotating rounds, 2,000,000 calls per sample. All variants retain both
stores. Matched Rust implements both explicit fused operations and both
stores. No speed claim for other source paths or full application.

Register ABI dependent-call pair:
- FP32 spill 4.284375 → resident 1.609292; Rust 1.591521 (2.66x speedup).
- FP64 spill 4.347771 → resident 1.729666; Rust 1.680271 (2.51x).

Compiler-shaped frame, final independent calls:
- FP32 baseline 1.029771 → compact 0.772646; Rust 0.771625 (25.0% less time).
- FP64 baseline 1.028271 → compact 0.771958; Rust 0.768167 (24.9% less time).

Compiler-shaped frame, final dependent calls (copy final result to next
input; additional memory traffic):
- FP32 baseline 9.687292 → compact 9.505104; Rust 9.531771 (1.9% less time).
- FP64 baseline 6.696500 → compact 5.773167; Rust 5.919833 (13.8% less time).
  Earlier independent replication gave the same ~25% improvements, but
  dependent gains varied 1.2% FP32, 2.7% FP64. Dependent results should not
  be overgeneralized. Simple residency alone gave inconsistent frame
  timings; the earlier FP32 dependent median regressed 1.15%.
  Keep the compact near-frame path candidate-only until source integration
  and whole-workload regression.

Raw 15-round summaries: register-summary-m4.json, frame-summary-m4.json,
frame-replication-m4.json. Both native fixtures use independent exact
integer FMA oracle already in fp-fused. Run this check.sh with ANTT and
fresh OUT. Register test in compiler/backend/refinement/arm64/tests/fma-chain.
