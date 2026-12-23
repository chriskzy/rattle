# Literal unsigned shift lowering on Apple ARM64

Parent e1e01ea4c5f3bf740092744b615cee95b542c25d. Existing MIR proof
and machine-model UBFM LSL/LSR decoders reused. Full-width unsigned u32/u64
only, known nonnegative literal or tracked count; effective positive counts
only; strict out-of-range and zero fall back, wrapping reduces modulo width.
Dynamic/signed-value/narrow/framed paths unchanged. A virtual count-kind
cast preserves proof facts for source signed counts without a physical
count operand. Exact leaf-only dead MOVZ and return coalescing reconstructs
each instruction and refuses count-as-source, mismatched counts, wrong
return move/width, variable shifts and non-leaf shapes.

Refinement history:
1. Immediate lowering with original unsigned count metadata proved both
   wrapping cases, but strict signed count cast proof refused: discarded.
2. Preserve the original count-kind virtual cast facts. Six export proof
   passes, strict u32 from five to four instructions, wrapping to two.
3. Retarget whole strict leaf to destination w0/x0 only when the now-dead
   count register is distinct from the shift input. Six functions reach
   two instructions incl RET, matching Rust. Prior zero-edge regression
   exposed a missing div-by-one rewrite; zero shifts retain old path.
   Final measured object byte-identical after that narrowing.
   `pass2.patch` reconstructs the intermediate (not retained due to zero
   fallback missing); don't use as production code.

M4 Max, identical ABI indirect call and varying rotation of candidate order,
15 retained one-million-call batches per symbol after five warmups:

| export | Baseline dependent ns | Pass 2 ns | Final ns | Rust ns | Final vs base |
|---|---:|---:|---:|---:|---:|
| l32 | 2.0452 | 2.0412 | 1.7917 | 1.7948 | -12.4% |
| r32 | 2.0590 | 2.0580 | 1.8027 | 1.8069 | -12.5% |
| l64 | 1.5617 | 1.5628 | 1.5582 | 1.5570 | -0.2% |
| r64 | 1.5645 | 1.5604 | 1.5622 | 1.5608 | -0.1% |
| wrapped32 | 2.0412 | 1.7976 | 1.7960 | 1.7917 | -12.0% |
| wrapped64 | 1.5433 | 1.5622 | 1.5559 | 1.5595 | +0.8% |

All six final instruction sequences match Rust's shift+RET.
32-bit dependent latency improves ~12%; throughput improvements 2.7–3.1%.
64-bit effects range -1.5% throughput time to +0.8% dependent time and are
not a demonstrated meaningful speedup. These are microbenchmarks, not
whole compiler or application gains. CSV variant IDs 0 parent, 1 pass2,
2 final, 3 Rust. 7,864,320 independent oracle comparisons per mode plus
917,504 earlier shift edge/dynamic checks, all passed. Strict 32-bit
out-of-range and negative signed-count exports refused with no object.
The existing compaction source object proof passed. Guard proofs 11/0/0;
cold Scalar check 148/0/0; measured and rechecked object proofs 3/0/0 and
byte-identical, SHA256 cf59e11e71b8ddb71af8b803a4520ecd96b44b3d5dc9a81bce17d426c835a250.
Linked measured dylib passed strict codesign.

To rerun: `ANTT=/path/to/antt bash run.sh /exact/parent`. This rebuilds
parent/final and Rust and runs differential oracles, invalid controls and
guard proofs. Intermediate data preserved for analysis only.
