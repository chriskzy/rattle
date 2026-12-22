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
current state. More general loops, variable bounds, memory/FFI effects and
automatic certificate synthesis are future work. Fixed-count proofs here
are specialized to 63 and 1000, not an arbitrary-count compiler theorem.

## Opt-in compiler integration

The Apple build script has a fail-closed experimental fallback for this
one exact lowered MIR, activated with RATTLE_COMPOSITIONAL_AFFINE_STUDY=1.
Only after the normal relocatable macOS export path refuses, the fallback
asks AnTT to admit whole-MIR equality against the certified loop. It
assembles the 2-instruction affine candidate, then the existing final
artifact-check invocation must admit exact MIR and object equality to the
certificate before it moves output into place. Unsupported MIR does not
get a new proof or a new trust assumption. It is neither a generic pattern
recognizer nor a production automatic loop optimizer. Layout changes in
future assembler versions fail the exact object comparison.

Run bash verify-cli.sh with ANTT set. It exercises compilation and
verification, altered source count, altered increment, mutated machine
instruction and the unchanged default refusal.
