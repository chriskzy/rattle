# Low contiguous unsigned bitmask lowering, M4 Max

Parent: 178b593620b646a46a58b1f4cddbe7b86058e867. Original source
`x & (2^k - 1)` may use UBFM/UBFX (low bits) with exactly the existing
ARM64 immediate decoder/model. No ISA approximation or FP change. Only
known, positive, strictly partial low masks are accepted, with exact
reconstruction after native log2; sparse, shifted, zero, full/overflow,
dynamic and signed operands are not selected. The default selects u32
only. u64 remains opt-in under existing --prefer-latency policy.

Refinements: (1) direct low-mask proof exposed the missing register-width
modulo simplification; (2) explicit bound simplification proved all six
single-op exports, but a composed mask+XOR exposed a symbolic normal-form
problem; (3) reverse the proven modulo/bit_and equation toward the MIR
bit_and expression so downstream bound facts remain available. Replace the
linear scan with native log2 and exact reconstruction. All measured leaf
bytes remained identical during these refinements. Default policy is narrowed
to the repeatably beneficial u32 scope.

Six selected leaves (all six in --prefer-latency, first three by default)
are two instructions including RET versus four to seven in the parent.
M4 Max native median ns/call, identical rotating indirect ABI batches:

| operation | Parent dependent | Selected dependent | Rust | Selected time reduction | Throughput time reduction |
|---|---:|---:|---:|---:|---:|
| m8 u32 | 2.0981 | 1.8034 | 1.7967 | 14.0% | 1.44% |
| m13 u32 | 2.0427 | 1.7936 | 1.7917 | 12.2% | 2.26% |
| m31 u32 | 2.0236 | 1.7767 | 1.7767 | 12.2% | 1.98% |
| m16 u64 | 1.6300 | 1.6281 | 1.6218 | 0.12% | -0.27% |
| m40 u64 | 1.6285 | 1.6486 | 1.6453 | -1.24% | 1.0% |
| m63 u64 | 1.5740 | 1.5844 | 1.5631 | -0.66% | 0.6% |

No meaningful isolated u64 gain. Exact final opt-in leaf object was byte
identical to measured candidate; parent default/opt-in leaf objects were
also byte identical. In final default object all three u64 function
instruction bytes were identical to baseline. Native signed linked dylibs
verified. 5,898,240 independent oracle comparisons per timing mode, two
final policy control runs of 917,504 cases each (zero/full/sparse/dynamic,
commuted/reused/unrelated operations). Prior shift edges also passed
917,504 checks. Guard checker 10/0/0 including all 94 valid partial widths;
cold Word 261/0/0, Scalar 148/0/0; object gates 3/0/0.

Mixed real 2x2 pixel compaction under matched parent/candidate opt-in policy
five rotated batches medians 1.0917→1.0638ns (2.56% reduction), Rust 1.0277ns,
all five rounds improved, 131,074 pairs oracle per invocation. This is a
small scoped improvement, not end-to-end codec speed. The pre-policy-scope
experiment (compound.csv) is preserved but not promoted as current default.
All benchmark CSV variant IDs 0 parent, 1 candidate, 2 Rust. Use
`ANTT=/path/to/checker bash run.sh /exact/parent` for a repeat.
