<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Compositional loop export proof (Apple arm64)

The original export uses fixed evaluator budgets (Arm64 2,000, Darwin 400)
and Scalar's 64-iteration proof unroller. This study does not change them.
It connects exact emitted machine instructions and the actual lowered MIR
through independently checked induction, then accepts exact Mach-O bytes
through a separate DirectExportCheck / verified_export_direct constructor.
The original export proof path stays unchanged. The expanded Darwin core and anonymous allocation intrinsics
shift this fixture's entry ID from 38 to 48 to 51. Each MIR module
now declares its entry_id once; the full lowered MIR equality is still
checked (no entry-name shortcut). The direct constructor is
not selected by default; the opt-in exact-MIR CLI is described below.

## Three refinement passes

1. Machine63 proves the actual 40-byte stock candidate's header, body and
   exit invariant including preserved registers/stack/memory. Its induction
   uses the real Arm64.Runs relation and same-image fetch requirements.
   Mir63 proves the actual frontend function 51's loop step, exit, entry,
   silent step composition and resulting MayEnd. Certificate63 and
   Object63 prove ImplementsExports for the original exact Mach-O.
2. Machine1000 / Mir1000 specialize the count to 1000 and recheck the full
   proof. The original stock compiler refuses this source; the extracted
   frontend MIR was compared with the count-specialized 63-case MIR in the
   entire normalized literal, not just its function body. The separated
   emit_leaf_candidate produces unchecked bytes only; its actual 40-byte
   output is checked against the proved object by verify-study.py.
   Neither candidate nor a mere arithmetic equality can enter the existing
   export checker. The full 1000-case machine and MIR induction is admitted.
3. ObjectAffine1000 certifies the stock compiler's 3-instruction affine
   replacement (ADD/MOV/RET) against the original 1000-iteration MIR,
   not merely the manually simplified source. ObjectAffine2_1000 certifies
   the independently assembled 2-instruction ADD/RET replacement against
   the same original MIR. The latter is byte-identical to optimized Rust's
   function text. The original loop's result holds for every u32 input,
   including modular overflow. No arbitrary affine-loop recognition or
   general automatic transformation is implemented yet.

The object files are recorded as exact Mach-O word lists, not prebuilt
binaries. Cold check before running: python3 mutant.py and
python3 verify-study.py. Set ANTT to the existing release executable.
The benchmark requires arm64 macOS, Xcode command-line tools and rustc.
Four rotating 2M-call passes on M4 Max gave the following medians
(ns/call, including driver overhead):

| Machine code | Instructions, dynamic | Median |
| --- | ---: | ---: |
| original 1000-count candidate | 7,005 | 522.090 |
| compiler's affine 3-instruction code | 3 | 1.0835 |
| verified direct affine 2-instruction code | 2 | 1.0385 |
| optimized Rust 1000-count source | 2 | 1.033 |

All four variants matched the checksum 4294731625342528 and each
invocation checked 65,536 seeded u32 inputs plus six edge cases. The
~503x improvement is against the certified but deliberately retained
loop, not against stock Rattle (which rejected this 1000-count source).
The 0.5% Rust difference is noise-level and the machine code is identical.
No general speed claim follows from this recurrence.

The mutation check rejects replaying the first iteration instead of the
current state. More general loops, variable bounds and memory/FFI effects remain future
work. The machine prefix studies remain specialized to 63 and 1000, while
the affine replacement proof can now be instantiated as described below.

## Opt-in compiler integration

The Apple build script has a fail-closed experimental fallback for an
affine recurrence shape, activated with RATTLE_COMPOSITIONAL_AFFINE_STUDY=1.
The ordinary relocatable macOS export path is tried first. The fallback
extracts a candidate function ID, loop limit, accumulator increment and
counter stride from the normalized MIR. It instantiates the closed proof
parameters in a private temporary AnTT project. A candidate is never
accepted until AnTT proves whole-MIR equality against the instantiated
proof template. The final artifact-check invocation must admit exact MIR
and Mach-O equality to the generated certificate before moving output
into place. No new trust assumption or proof cap is introduced.

The supported shape is an exported u32 function with one input, an
initialized accumulator holding that input, a counter initially zero,
a strict upper-bound test, a wrapping-add accumulator update by a
nonnegative literal and a positive literal counter increment. The counter
must land exactly on the limit with no overflow; there may be at most
65,535 iterations in this study and the resulting delta must fit one
unsigned ADD-immediate (0..4095). The exact template fixes all other
semantics including the return, purity, variable types, and symbol name.
A match with different semantics is rejected by the proof, even if the
numeric extraction succeeds. These are closed, independently checked
instances of a recurrence proof, not a universally quantified optimizer
over arbitrary MIR. Layout changes in future assembler versions fail
the exact object comparison.

Examples accepted by the generated certificate:

| Limit | Counter stride | Increment | Iterations | ADD immediate |
| ---: | ---: | ---: | ---: | ---: |
| 1000 | 1 | 3 | 1000 | 3000 |
| 210 | 3 | 5 | 70 | 350 |
| 1200 | 2 | 4 | 600 | 2400 |

Run bash verify-cli.sh with ANTT set (Python 3, Clang, arm64 macOS).
It exercises all three positive instances, native edge and seeded
reference checks, altered return, nondivisible counter, out-of-domain
delta, mutated output instruction and unchanged default refusal. The
original fixed-case benchmark remains separately reproducible.

Core compatibility: the frontend may retain unrelated intrinsic helper
definitions even when the selected function calls none of them. The
generator now binds the actual single export ordinal, isolates only its
balanced function record to extract candidate constants, and preserves
the complete actual definition tail in the private certificate project.
The entry function itself is still the independently constructed loop
template. Whole-MIR equality, entry lookup, context, operational
non-calling loop execution (including boot and return) and exact object
certificate are all checked against that full actual program, so a
different suffix can succeed only by admitting those proofs. This is
per-instance verification, not an assumed general equivalence of unused
definitions. The fixed historical benchmark uses its original static
definition tail.
