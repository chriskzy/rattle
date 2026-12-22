# Strict packed conversion lowering (candidate, not enabled)
Run on Apple Silicon: `ANTT=/absolute/path/to/antt bash check.sh`.

This exercises the actual Stage0 MIR operation shape and typed local homes.
The recognizer rejects mismatched lane widths/counts, signedness, sizes,
overlap and frame bounds. Its candidate bytes are checked against clang
(five instructions for the small frame example), extracted from the MIR
recognizer (not handwritten in the C program), and run inside a synthetic
stack activation against signed and unsigned C scalar conversions.

The low-level `RattleArm64.PackedCast` proofs show the instruction sequence and
memory access rights, rejection on denied accesses, explicit FPCR guard,
sticky IXC state, and strict MIR conversion arithmetic. `Invariant.antt`
shows that V0 preserves actual activation register obligations, without
weakening GPR command preservation.

Still gated: ordinary source frontend lowering, default FPCR across all
reachable calls, simulated frame-local writes and lane semantics integrated
into Control's supported-body proof, and the complete signed source build.
No whole-compiler or Rust runtime comparison is claimed by this fixture.
