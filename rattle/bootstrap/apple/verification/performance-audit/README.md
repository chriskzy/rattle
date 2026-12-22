<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0; see RATTLED.md for scope and prior permissions. -->

# Apple Silicon compiler and numerical performance audit

Scope: fork head 7cb4f8816, M4 Max, compute-heavy numeric and model kernels,
not an exhaustive audit of every language crate. The objective is 2×
**equal-work, equal-result wall-clock throughput**, not a relaxation of proof
or numerical contracts. Report runtime and compiler/proof latency separately.

## Ranked engineering work

| Priority | Source evidence and constraint | Smallest useful change and acceptance test |
|---|---|---|
| P0 | [Apple bootstrap](../../../../README.md#apple-bootstrap) is not the self-hosted x86 O3 backend. The [optimizing backend](../../../../compiler/backend/codegen/optimizing/README.md) explicitly targets x86-64; the existing [MIR optimizer](../../../../compiler/backend/passes/optimize/README.md) already supports specialization, inlining, propagation, splitting, promotion, dead assignments and control simplification. | Reuse proven target-independent transforms on the ARM64 path where their prerequisites hold. Measure generated code, selected/fallback counts, stack bytes and exact replay against unchanged source. Avoid rebuilding a second MIR optimizer. |
| P0 | [Packed cast library](../../../../library/core/src/simd/casts.rt#L112-L184) converts one lane at a time via temporary arrays. The new [typed recognizer](../../../arm64/backend/src/Statements/PackedCasts.antt) emits five machine instructions for its supported frame-home fixture, but [Control](../../../arm64/backend/src/Control.antt#L61-L80) has not admitted it. | Complete source-frame simulation plus FP environment and internal call invariant, then choose the packed operation from the library only for covered shapes. Extend N, tails, unsigned/signed, and narrowing one operation at a time; oracle includes extrema, rounding ties and NaNs for float casts. |
| P0 | [Scalar float emitter](../../../arm64/backend/src/Statements/Floats.antt#L30-L72) brings both operands through GPRs into V0/V1, moves the result back into a GPR and [stores to the home](../../../arm64/backend/src/Statements/Calls.antt#L55-L65). Relative to a register-resident chain, each arithmetic step can incur two loads, three GPR/vector moves and a store. Its proof is not yet admitted for ordinary scalar FP32. | Introduce scoped V-register homes for a bounded, straight-line typed float chain; only spill at actual lifetime/ABI barriers. Prove preserved registers, legal memory, FPCR and exact FPSR effects. Compare emitted instructions, spills, and dependent-chain timing to native Rust, not a synthetic instruction count alone. |
| P1 | [MIR semantic scope](../../../../logic/semantics/README.md) excludes binary16, alternative rounding and exception flags; [FP16 matrix study](../fp16-matrix-study/README.md) demonstrates native widening/FP16 instructions and data reuse. | First verified FP32 multiply-add (explicit fused semantics only), then FP16 storage and FP32 accumulation with exact binary16 conversion, and SDOT/UDOT/USDOT quantized dot products. Match the existing arithmetic order or state a distinct equivalence contract. Test all tails, overflow, signed zero, subnormal, NaN classes/flags. |
| P1 | A strided scalar GEMM reads the same right-hand data repeatedly. The native study measured 3× from four-row reuse, while changing widened FP32 FMA to FMLAL inside the same four-row tile was only ~1%. [Rust controls](../rust-controls/README.md) show 27–74× vs an intentionally simple multi-row strided loop; that is Rust vs Rust, not a Rattle gain. | Deliver a bounded buffer/stride ABI and checked tiles; keep accumulators in vector registers; pack RHS only when reuse pays; share loads between output rows, preallocate scratch, handle odd tails without per-element dispatch. Profile cold/warm packing and memory movement; compare single-thread Rust matrixmultiply and platform libraries at the same precision, shapes and copy policy. |
| P1 | [Integer object backend](../../src/Scalar.antt) still materializes repeated masks/counts, e.g. narrow signed rotate masking; [matched shift probe](../shift-counts/README.md) already cut the pixel kernel 42→37 instructions, 9.4% lower elapsed. Richer [ARM semantics](../../../../compiler/backend/refinement/arm64/README.md) already model bitfields and immediates. | Add verified immediate LSL/LSR/UBFM, logical-bitmask immediate, shifted-operand forms and strength reduction of exact constant unsigned divisors. Do not fold checked overflow or signed division semantics incorrectly. Differential edge tests and instruction-count gates; retain current fallback. |
| P2 | [SIMD elementary library](../../../../library/core/src/simd/elementary.rt) sends f64 through [of_wide](../../../../library/core/src/num/elementary/lanes/estimates.rt#L36-L43) which is explicitly one-by-one. Some f32 hard lanes also fall back. Existing contracts bound error and special values; changing coefficients changes the model. | Reuse the existing range reduction / polynomial with a vector fast lane and masked scalar exceptional fallback. Profile exp/log/tanh/sqrt/div separately across ordinary and adversarial values. Only add reciprocal approximations or reassociation under an explicit separate error contract. |
| P2 | [Heap VMA behavior](../../../../library/heap/README.md) explains Linux limits caused by disparate advice and many mappings, not a global 64 GiB tensor cap. Apple's runtime still has only limited calls; [mmap/typed FFI prototype](../../../../logic/darwin/foreign-weight-prototype/README.md) is not runtime integration. | Bounded read-only weight mapping with file identity, checked byte range, stable lifetime, arena reuse, typed pointer+length+stride foreign wrappers. Measure bytes copied, peak RSS and model load latency separately. Apple Accelerate/Metal are useful comparison/conditional foreign paths, not a proof of external kernels. |
| P2 | [Proof cache](../../../../../antt) now genuinely reuses same signed code identity. [BPE certificate](../../../../logic/semantics/tokenizer-table-prototype/README.md) shows 32,768 rows pass in 512 chunks without lifting the 50M task cap. | Reuse content-addressed proof DAG and independent certificates; test changed dependencies, invalid summaries and reproducibility in cold/warm builds. This is build time, not application throughput. |
| P3 | [Subnormal control](../../../../compiler/backend/refinement/arm64/tests/dot-cast/README.md) measured 1.677 vs 1.675 ms on M4 with IEEE vs flush mode; flushing changed results. | Keep strict IEEE default. Add opt-in distinct contract only after measured optimizer throughput gains on real data, with exact handling of FPCR, signed zero and error. Not a current performance opportunity on this Mac. |

## Fresh native cast control (not Rattle performance)

`cast.c` compares a scalar int32→float32 loop with explicit four-lane NEON
on this Mac. Both run the same elementwise conversion in default FP mode,
with scalar auto-vectorization disabled, including non-multiple-of-four tails. The harness refuses non-default FPCR.
Compile:
```sh
xcrun clang -O3 -mcpu=apple-m4 -fno-vectorize -fno-slp-vectorize \
  -ffp-contract=off -Wall -Wextra -Werror cast.c -o /tmp/rattle-cast-control
/tmp/rattle-cast-control
otool -tvV /tmp/rattle-cast-control | grep scvtf
```

Three separate executions, 11 alternating timing observations per size;
allocation and initial equality checks are outside the timed region.
These are cache/warm-array microbenchmarks, not disk streaming, with bitwise
comparison of all 4,263,945 output lanes per execution (12,791,835 overall).
Disassembly showed scalar SCVTF and packed SCVTF.4S. Potential is proven by
native C measurement; direction is to enable Rattle's checked candidate.

| Elements | Scalar (ns/lane range of medians) | Packed (ns/lane) | Ratio |
|---:|---:|---:|---:|
| 4,099 | .152–.426 | .075–.174 | 1.82–2.45× |
| 65,539 | .181–.244 | .077–.082 | 2.22–3.15× |
| 4,194,307 | .185–.185 | .080–.080 | 2.31–2.32× |

Small working-set results varied with concurrent machine load; the larger
case was more repeatable. Original exploratory runs without the explicit
FPCR check gave 2.01–2.70× across sizes. Use the checked large-array
result (approximately 2.31×) as the more conservative control.

## First-principles 2× target

Runtime is bounded by arithmetic throughput, memory bandwidth and dependency
latency. For GEMM, reuse raises arithmetic intensity: a four-row tile reuses
one RHS vector for four independent outputs; it does not change arithmetic
precision or order. Prefer eliminating traffic over faster instructions that
still fetch the same data. For inference decode, actual weight traffic and
memory bandwidth can dominate; packing alone will not guarantee 2× end to end.

Amdahl's law: total speedup = 1/((1-f)+f/s). A 3× kernel win gets to 2× overall
only if at least 75% of baseline time is in that kernel. A 2.4× cast speedup
needs about 86% of baseline time spent casting. We need a measured profile
and combined equal-result tests rather than multiplying independent ratios.

Acceptance sequence: (1) source → typed MIR → verified object; (2) compare
exact source-generated scalar/packed cast plus Rust; (3) source-generated
FP32 register chain; (4) bounded matrix ABI and four-row tile, versus Rust
same accumulation order; (5) matched FP16 or quantized kernel; (6) full
representative workload, including dispatch, packing, I/O and allocation.
Report median and spread, at least three independent trials, exact inputs
and target flags. A numerical exception, unproved code, or memory regression
blocks promotion. Keep cold and warm compiler/proof timings separately.

Not checked: all library math proofs, complete self-hosted ARM64 build,
real model serving, full FFmpeg workload, or native Accelerate/Metal support.
No global 2× runtime improvement is claimed.
