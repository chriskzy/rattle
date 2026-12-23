# Scalar integer to IEEE float: default-FPCR contract

`SCVTF` and `UCVTF` already had instruction encoding and numerical models, but
`exec_instr` previously assumed round-to-nearest for any FPCR and did not set
sticky FPSR.IXC. This corrects those two issues for all eight 32/64-bit integer
(width and signedness) × binary32/binary64 scalar combinations. Nondefault FPCR
is rejected in the model; hardware remains free to obey its configured modes.
Any future support for another FPCR mode must use its matching numerical and
exception semantics. No change is made to other scalar floating operations.

`ScalarCast.antt` proves the entire scoped state transition, preserved memory,
GPRs and other vector registers, SP, NZCV, FPCR and thread/exclusive state. The
FPSR property explicitly preserves existing bits and accrues IXC. It also
connects the typed MIR strict integer rounding result to the modeled machine
result for all eight signatures. The `Darwin` refinement proof covers both
FPCR branches. These are ISA/refinement proofs, not source compiler proofs.

## M4 Max validation (22 December 2026)

* `ScalarCast.antt`: 11 declarations admitted, 0 rejected, 0 holes.
* Darwin `Instructions.antt`: 37/0/0; Arm64 instruction tests: 167/0/0.
* `emit.antt` checks all eight encode/decode instruction sequences: 12/0/0.
* Native test: 1,836,032 values matched a bit-exact independent integer-only
  IEEE round-to-nearest-even encoder, including sticky FPSR checks. It covers
  both initial FPSR=1 (IOC) and FPSR=17 (IOC+IXC), signed minima, unsigned maxima,
  65,536 sequential positive and negative values, pseudorandom 64-bit values,
  and ±128 around each power of two. The hardware upward-rounding control
  changed 16,777,217 from the default 0x4b800000 to 0x4b800001.
* Optimized Rust (`opt-level=3`, `target-cpu=native`) disassembles identically
  for all eight typed native leaves: a single scalar `scvtf`/`ucvtf`, then `ret`.
  Identical instructions imply identical leaf instruction count; this is not
  a measured compiler-generated source speedup. There is no throughput claim.

```bash
export ANTT=/path/to/built/antt
$ANTT check --no-cache rattle/compiler/backend/refinement/arm64/src/ScalarCast.antt
$ANTT check --no-cache rattle/compiler/backend/refinement/darwin/src/Instructions.antt
$ANTT check --no-cache rattle/compiler/backend/refinement/arm64/tests/src/Lib.antt
bash rattle/compiler/backend/refinement/arm64/tests/scalar-cast/check.sh
```

## Remaining source gap

The existing validated packed source path supports signed/unsigned four-lane
32→32 conversions. Scalar int→float source MIR still cannot complete because
`bootstrap/arm64/backend/src/Statements/Floats.antt:float_code` expects both
operands to be floating formats; more importantly, scalar special fallback is
excluded by the checked `supports_body` theorem. The scalar machine correction
here is a prerequisite for a precise frame/address/write/continuation proof,
not authorization to enable unsupported source code.

Subsequent source work now closes the narrow 32-bit integer → binary32
source path; see [`reference/stage0/tests/macos-scalar-cast`](../../../../../../reference/stage0/tests/macos-scalar-cast/README.md).
The above was the prerequisite machine-layer finding; 64-bit integer and
binary64 source paths remain separate tasks.

The later width/format generalization of the Stage 0 source proof extends this
same checked path to all eight signatures; see the source smoke document for
its exact validation rather than interpreting the older remaining-gap paragraphs
as the current status.
