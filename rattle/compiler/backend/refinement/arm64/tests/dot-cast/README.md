# Packed Mac casts, INT8 dot products and the remaining boundaries

The Arm64 model and encoder now cover the 128-bit forms of SCVTF/UCVTF
(signed/unsigned int32-to-binary32) and SDOT/UDOT/USDOT. USDOT is the
Apple Silicon analogue of **non-saturating** x86 VPDPBUSD: four
unsigned-byte × signed-byte products are accumulated modulo 2³² per
lane. Not VNNI's saturating form, and not an x86 opcode transplanted to
Arm. The emitted test leaf uses Rattle's encoder. Test buffers are
supplied by a native C caller during the test, not validated by the leaf.

On M4 Max, the five generated native leaves matched 786,432 dot lanes
and 524,288 int-to-float results against scalar oracles with automatic
vectorization disabled. The Arm model tests check exact opcodes,
round-trips, signed extrema, ties around ±2²⁴ and mixed-sign wrapping.
The test requires default FPCR and a CPU with the dot-product features
(Applicable to this M4 Max). This does not add automatic selection
from ordinary Rattle source. The instruction model accepts only default
FPCR for these casts and records the sticky FPSR inexact flag (IXC) when
any lane loses nonzero low bits. The native test confirms that upward
rounding changes the bits for 16777217 (0x4b800000 → 0x4b800001), and that
an exact operation preserves a seeded FPSR bit while an inexact operation
adds IXC. Both registers are restored after the check.

The full program's Darwin entry model sets FPCR to zero, but the local
Arm64 statement proof starts with an abstract CPU and its register
invariants do not currently establish this value. Before ordinary source
can lower to SCVTF, carry a default-FPCR invariant through entry and
internal calls (and prove any host boundary preserves it), or implement a
separate explicitly round-to-nearest lowering. The existing float-to-float
backend route is not a substitute for signed int-to-float lowering.

\`\`\`sh
w=rattle/compiler/backend/refinement/arm64/tests
antt/target/release/antt check --no-cache "$w/src/DotCast.antt"
bash "$w/dot-cast/check.sh"
\`\`\`

## Remaining boundaries and what was reproduced

| Asked about | What changed / what we measured | Not fixed or proved |
|---|---|---|
| Scalar SIMD float casts | Mac packed SCVTF/UCVTF encoded, model-checked and run. On x86 the verified packed instruction already exists for loops; explicit SIMD casts still fall through to scalar lanes. | Normal MIR/source selection on Mac. On x86 wire the signed i32→f32 case to the existing packed vectorizer proof, not a duplicate encoder. |
| VPDPBUSD, VNNI and FFI | Mac USDOT covers the mixed-signed arithmetic directly. The x86 conditional foreign-code verdict rejects named asm routines generally, not only VNNI. Verified in-tree VNNI exists with matching ISA profiles. | Nothing removes CPU/profile guards or extends the x86 conditional proof. macOS still needs a typed host boundary and source lowering. |
| Subnormal floats | Isolated FPCR experiment, defaults restored. SIMD FMA on actual subnormals took 1.677 ms with IEEE behavior vs 1.675 ms with flush enabled (14 rotating rounds; overlapping spread). Flush turned tiny nonzero results into signed zero. | No optimizers switched to flush by default and no speedup established. A future opt-in mode must have a separate contract and model, including input/output handling and rounding state. |
| 50M-step BPE cap | [Representative certificate](../../../../../../logic/semantics/tokenizer-table-prototype/README.md): 32,768 ranks, 512 chunks, 513 declarations accepted under unchanged cap; largest task 929,846 vs 50M for the monolith. | No built-in Rattle BPE tokenizer/validator was found, so no production tokenizer wired. Bind any future search layout to the certified table. |
| Tensor VMA limit | [Native bounded Linux reproduction](../../../../../../library/heap/verification/vma-prototype/README.txt): the same 256.25 MiB mapping pattern used 128 VMAs when advice alternated, one with uniform advice or a single arena. | Not a hard 64 GiB tensor cap. Full-size case, stock Rattle heap integration, and any macOS allocation claim were not tested. Keep Linux memory policy local to the arena, not a host setting. |
| File mmap and typed FFI | [Conditional model and Mac snapshot/ABI harness](../../../../../../logic/darwin/foreign-weight-prototype/README.md): restricted immutable snapshot, checked lengths/aliases, staged result, stale-token and double-unmap rejection. | Not a new Darwin syscall in Rattle or a proof of the C shim/foreign code/GPU kernel. Full integration needs file identity, permissions, offset, failure and lifetime in the actual Darwin machine relation. |

The FP control has a standalone repro:

\`\`\`sh
xcrun clang -O3 -mcpu=apple-m4 -Wall -Wextra -Werror "$w/dot-cast/subnormals.c" -o /tmp/rattle-fp-control
/tmp/rattle-fp-control
\`\`\`

It toggles FPCR only in its test process and restores it. Do not use the
timings as a claim about a particular optimizer or model. See the
[existing VNNI gate](https://github.com/anthropics/rattle/blob/3237c149/rattle/compiler/proving/prover/src/verdict/assuming.rt#L202-L205)
and [native link profile checks](https://github.com/anthropics/rattle/blob/3237c149/rattle/compiler/proving/prover/src/link/routines.rt).

## Scoped cast effect proof
`src/PackedCast.antt` proves the exact architectural result of the packed
conversion at default FPCR and rejection in other FPCR states; unchanged
GPRs, memory, stack, NZCV, exclusive monitor and thread pointer; unchanged
vectors except the explicit destination; the exact conditional IXC update;
and composition for two conversions sharing one scratch vector register.
Run independently with the same AnTT binary and native extensions:
```sh
cd rattle/compiler/backend/refinement/arm64
../../../../../antt/target/release/antt check --no-cache src/PackedCast.antt
```
This proves the modeled instruction effect, not an ABI across a function
call, a complete Stage0 lowering, or end-to-end FP32 compilation. The library
still requires a scoped-scratch invariant for the higher-level compiler proof.
