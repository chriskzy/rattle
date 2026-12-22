# Strict binary32 to binary64 on Mac ARM64

Current source capability: strict copy of a scalar binary32 home to a
distinct scalar binary64 home, expressed through MIR rounding_cast.
The new recognizer admits only width-matched non-overlapping typed homes
within the activation frame. Simple lowering and integer-cast lowering
retain priority; narrowing, alternate rounding modes, and mismatched
types are not claimed. The source proof treats any NaN as strict MIR
fault; it does not use the arbitrary payload of hardware as a strict
MIR value.

The machine's FCVT D,S path is separately accurate even on NaNs: the
default ARM FPCR preserves sign/payload, quiets signalling NaNs, and
sets sticky IOC; the proof rejects nondefault FPCR rather than treating
it as nearest-even. All non-NaNs including subnormals, signed zeros and
infinities are widened exactly. Existing RattleFloats.Proofs.Narrowing
'widened' theorem establishes exact rounding of any binary32 fitted
value to binary64 (up to canonical NaN); our machine proof explicitly
distinguishes the real hardware NaN payload.

The emitted frame candidate is ordinarily two frame LEAs, LDR S0,
FCVT D0,S0, STR D0, with full machine state/read-write bounds and exact
MIR continuation proofs. It carries normal activation readiness through
the write and maintains default FPCR. This does not claim whole-loop
register allocation parity. The optimized Rust leaf is literally the
same FCVT D0,S0 / RET machine instruction pair; measured separate
native test uses 1,572,900 output/FPSR checks against a raw integer IEEE
oracle (both Rust and checked emitted machine words). Nondefault DN
hardware test confirms a different NaN encoding, which the model
correctly excludes. No proof limits were altered.

The native instruction capability enables only widening. Existing
scalar FP add/sub/mul/div, narrowing, FMA and vector arithmetic still
need FPCR/FPSR-correct models plus source continuation proofs; the
pre-existing backend emitter alone is not a checked implementation.
Binary16 is storage-only today (no global MIR binary16 Format), and
new FCVTL half-storage primitives do not change that.

## Signed source regression and benchmark

Run the fixture with Bash 5, GNU tools on PATH, and ANTT pointing to the
built checker. The source oracle independently computes 262,144 expected
inputs in two checksums (broad non-NaN and subnormal-only), plus 14 exact
boundary cases. No skips or stubs are allowed and the actual signed
Mach-O must exit 37. This exact fixture produced 64/0/0 backend and
9/0/0 image declarations, with zero skips/stubs, 13/0/0 typed recognizer
gate and native exit 37. Actual disassembly has 16 FCVT D,S instructions
(14 individual boundaries, two loop conversions). Signed artifact
SHA256 ed20b1b42b9e311025838e7499a10851eb899526ec1b514a55377c8851bc31b0.
Separate cold Control proof has 68 declarations admitted, 0 rejected,
0 holes. ARM ISA tests 251/0/0, Darwin instructions 37/0/0, checked
native leaf emitter 5/0/0.

Set OUT to a fresh path to preserve the successful artifact. Compile
rust.rs with `rustc -C opt-level=3 -C target-cpu=native`, and use
`python3 bench.py PATH_TO_OUT/scalar PATH_TO_RUST`. Both source
programs check the same 14 edges and two loop checksums, exit 37.
The raw launch timing receipt keeps fifteen rotating samples each.
Median on M4 Max was Rattle 12.0015 ms, Rust 2.624625 ms (4.57x
slower Rattle, including process launch). This contrasts with exact
machine leaf parity; the compiler currently materializes stack homes.
No percent speedup is asserted for source capability that previously
did not have a verified lowering.
