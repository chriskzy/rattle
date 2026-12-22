# Verified unsigned literal rotations on ARM64

Exact parent `462b2c48391d8a84466e25673b637c48033cae50` (Apple M4 Max).
Three experiments, against identical source and Rust native
`-C opt-level=3 -C target-cpu=native`.

1. Emit immediate ROR (EXTR with equal operands) for known u32/u64
   rotate-left/right counts. Recover only actual constant metadata from
   literal or folded local values; normalize the count modulo width.
2. For u8/u16, duplicate a bounded lane with one ADD LSL and select its
   rotated window with UBFX. The existing bit-window theorem plus exact
   intermediate-width bounds proves the result. For a zero-reduced count
   use the ordinary narrow mask and prove the identity.
3. Coalesce an exact terminal ROR into the ABI result register. In the
   narrow, single-parameter leaf of matching ABI type, also eliminate
   the redundant initial mask and target UBFX directly to w0. The full
   leaf bytes, ABI type, source/destination, width, and move/RET are
   matched; other shapes are retained.

Cold final backend library admitted 131/0/0. The final measured object is byte-identical to pass3. All three passes compiled and verified real Mach-O object exports
3 admitted/0 rejected/0 holes. No proof limit changes. No SIMD or
GPU requirements, no iOS speed claims. Unknown/dynamic and signed
rotates retain their original lowering; signed literal MIR proof
experiments were not retained.

30 retained rotating measurements of 1M calls per arm; ms/1M = ns/call.
Dependent-input medians (five-arm final rotation):

| Kernel | Parent | Pass 1 | Pass 2 | Pass 3 | Rust |
|---|---:|---:|---:|---:|---:|
| rr32 | 2.0614 | 2.0585 | 2.0528 | 1.8032 | 1.8137 |
| rl32 | 2.0735 | 2.0717 | 2.0705 | 1.8187 | 1.8190 |
| rr64 | 1.5558 | 1.5735 | 1.5703 | 1.5734 | 1.5712 |
| rl64 | 1.5728 | 1.5794 | 1.5769 | 1.5786 | 1.5783 |
| rr8 | 3.3565 | 3.3672 | 3.0952 | 2.5679 | 2.5806 |
| rl16 | 3.3793 | 3.3725 | 3.0603 | 2.5494 | 2.5709 |

32-bit dependent latency falls 12–13%, narrow 23–25%, reaching Rust
parity. 64-bit latency is unchanged within roughly 1% noise despite
shorter sequences. All six independent-input throughput medians were
0.6–3.5% lower time than parent, no program-level claim. Narrow sequences
shrink from 15/19 to 3 instructions including RET, and fullword
sequences to 2. 9,830,400 native oracle checks per final timing mode.
Each raw CSV contains ordered arms: pass1 0 parent,1 pass1,2 Rust;
pass2 0 parent,1 pass1,2 pass2,3 Rust; pass3 0 parent,1 pass1,2 pass2,
3 final,4 Rust. Preserve these separate rounds; do not pool.

New encoding formula audit compares 29,160 instructions to the Apple
assembler, including register/width/shift boundaries. Exact guard
study 13 admitted/0 rejected/0 holes and all four deliberate guard
mutations refused. The 19,398,656 edge and dynamic oracle checks passed. The edge fixture covers every reduced rotation
count in 8/16-bit widths, all 65,536 narrow values, the full-word zero,
exact-width, excess and UINT32_MAX counts, and dynamic fallback.
Run `run.sh EXACT_PARENT_WORKTREE` with `ANTT` to reproduce
final-vs-parent-vs-Rust with edge tests; original intermediate
measurements are retained in CSVs.
