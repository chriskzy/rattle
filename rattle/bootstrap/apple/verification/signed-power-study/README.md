# Verified signed power-of-two arithmetic on Apple ARM64

Exact parent: `80f918f5b79ea855e04d05aa798ba80dccc8acc6`. Three
retained experiments against the original materialized constant + SDIV
(and MSUB), and native Rust opt-level=3, target-cpu=native.

1. Bias negative inputs before arithmetic shift. Signed division must
   truncate toward zero, not the floor produced by a bare ASR. Exact
   modulo-32/64 arithmetic model and decoder prove the emitted bytes.
2. Fold bias's right shift into ADD's shifted operand, and remainder's
   multiply into SUB's shifted operand; no extra register or constant.
3. Retarget only an exact complete terminal leaf's final ASR or
   shifted SUB straight to the ABI result register, eliminating MOV.
   The full sequence's width, scratch/operand separation, and exact final
   move/RET are all checked. Other shapes are retained.

Each stage's source was compiled and independently verified as an actual
Mach-O object (3 admitted/0 rejected/0 holes). The final candidate
`--prefer-latency --object` bytes match measured pass3 exactly. No
verification or step ceilings were removed. The final normal/default
object is byte-identical to the original parent. We **do not enable
these faster dependent-chain kernels by default**: independent-input
remainder loses a few percent.

M4 Max, 30 retained rotating measurements, ms for 1M calls = ns/call.
Dependent-input medians, using all five arms in one rotation:

| Operation | Parent | Pass 1 | Pass 2 | Pass 3 | Rust |
|---|---:|---:|---:|---:|---:|
| i32 div8 | 3.6172 | 2.8385 | 2.8382 | 2.5833 | 2.3271 |
| i32 rem8 | 4.6445 | 3.8676 | 3.3536 | 3.0994 | 2.3256 |
| i64 div8 | 3.0865 | 2.3254 | 2.3253 | 2.3254 | 2.0744 |
| i64 rem8 | 4.1335 | 3.3549 | 2.8402 | 2.8382 | 2.0664 |

Parent-to-final latency falls 25–33%; Rattle still has 11–37% more latency than Rust
(depending on operation). No aggregate inference claim. Independent
throughput: parent/final 1.0820/1.0814, 1.0665/1.1054, 1.0772/1.0872,
1.0447/1.0935 ns/call respectively. No general throughput win; default
policy unchanged. Raw CSV arms pass1 experiment: 0 parent, 1 pass1,
2 Rust; pass2 experiment: 0 parent, 1 pass1, 2 pass2, 3 Rust; pass3
experiment: 0 parent, 1 pass1, 2 pass2, 3 pass3, 4 Rust.

The final lane extends the same exact proof to positive powers
2,4,8,16,32,64,128,256,512,1024,2^30 (i32/i64), plus 2^31 and 2^62
(i64). This is a deliberately finite verified family: generic unknown
exponent SMT trial failed; do not claim all positive powers. Other
divisors including sign-bit/negative/unsupported powers fall back to
the ordinary SDIV and remainder path, retaining the existing checks
for zero and INT_MIN/-1. The default policy is also retained for
framed functions. No iOS timing result.

5,254,100 independent native oracle comparisons passed per final timing
mode, including INT_MIN, INT_MAX, wrapped negatives/nonmultiples, and
edge neighborhoods. Both benchmark result digests and direct
signed arithmetic oracles agree. 20,304 A64 encodings compared against
the Apple-native assembler. Independent Lean proofs in
`../lean-arithmetic-study/BitVector.lean` also pass; real object
proofs make this stronger than testing alone. All 64 real exports in
eight build batches admitted 3/0/0 each, and 16,813,120 family native
oracle comparisons passed. Disassembly confirms 48 bias-optimized
kernels (96 ASRs) and 16 hardware SDIV fallbacks (8 MSUB for remainder).
Cold final backend proof 131/0/0, guard declarations 19/0/0; four
deliberate guard removals (signed width, both terminal return guards,
shift range) were refused. Unconstrained signed overflow and zero
divisor are checked by the negative fixtures.

Run `run.sh BASELINE_CHECKOUT` with `ANTT` and `LEAN` to reproduce
final results (three-way comparison, plus whole family and guards).
Historical raw CSVs preserve the original five-way experiments.
