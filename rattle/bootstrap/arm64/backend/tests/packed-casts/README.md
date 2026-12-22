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

### Frame/machine simulation milestone

`RattleMiniArm64.Statements.PackedCasts.plan_cast_sound` now ties
every accepted cast plan to its actual local homes and the complete guard.
`RattleMiniArm64Proof.PackedCasts.packed_code_runs` proves the full candidate
in the ordinary backend `Runs`/`Reaches` relation: with a valid frame base,
depths, available read/write rights and default FPCR, both frame-relative
addresses are correct, then the memory result is precisely `stored 16 dst
value old_bytes`, where `value` is the packed conversion of the original
source snapshot. It explicitly transports read/write rights through
unchanged simulation metadata; it does not assume rights for later states.
The instruction round trips are checked against actual ARM64 decode.

Check from `rattle/bootstrap/arm64/proof` with the same tool:
```sh
"$ANTT" check --no-cache --step-limit 400000000000 --memory-limit 256GiB src/PackedCasts.antt
```

This establishes the frame byte-level machine execution, not yet a complete
source statement simulation. The remaining bridge is to prove the source
MIR local values correspond to these frame bytes, lift the byte write into
the source frame/heap/local-value agreement and preserve the activation's
register obligations for the complete sequence, propagate default FPCR
across reachable calls, then route the statement through Control's
supported-body and execution proof. The ordinary compiler still does not
select this candidate.
