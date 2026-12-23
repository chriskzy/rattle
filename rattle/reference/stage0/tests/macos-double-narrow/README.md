# Verified default-FPCR strict binary64→binary32 narrowing

The machine model shares FpArithmetic.round_with_status with add/sub/mul/div,
using exact finite ratios in real-value units. It preserves signed zero,
handles ties-to-even, finite overflow and inexact, and ARM tininess before
rounding. Infinities do not raise flags. NaN conversion copies sign and high
22 payload bits (29 low bits dropped), sets quiet, and raises IOC only for
signalling NaNs. Cumulative FPSR is ORed, not replaced. Nondefault FPCR is
outside the supported domain. Strict source semantics fault on NaN rather
than equating a hardware payload to a canonical MIR value; no hardware
trap is asserted. The typed source recognizer requires nonoverlapping,
in-bounds scalar 8-byte input and 4-byte target homes.

## Evidence

The independent integer oracle covers 791,382 raw binary64 values including
all binary32 exponent transitions, midpoint neighbours, subnormal/normal
ties, overflow, both signs, NaN payload/signalling and broad random values.
All 1,582,764 native output+sticky FPSR comparisons pass (checked encoder
and optimized Rust); native FCVT S,D + RET is instruction-identical Rust,
including a nondefault DN control. Encoder 5/0/0 and 908 independently
predicted model declarations 908/0/0 cold; DoubleNarrow 9/0/0, Darwin
37/0/0, source proof 8/0/0 and Control72/0/0.

Cold Stage0 signed executable passed 20 exact boundary values and 262,144
checksum operations (262,144 inputs over 131,072 broad/target-range pairs),
exit37. Backend64/0/0, image9/0/0, gate16/0/0, zero skips/stubs, codesign
verified. 22 FCVT S,D instructions actually emitted.
SHA256 5ecc2884ab8407b394bd3f767fb78f7581fd9644edc94d81626f765b5a1c9782.

Matched process-launch benchmark, 15 rotating rounds: median 14.171667 ms
Rattle, 3.160417 ms Rust (4.48x slower; remaining source stack/home overhead).
The leaf instruction is already as fast as Rust's instruction; this is
not a claim of end-to-end parity. Raw timings are launch-timings-m4.json.

Run check.sh with ANTT, Bash5/GNU tools on PATH and a fresh OUT directory.
Native fixture compiler/backend/refinement/arm64/tests/double-narrow/check.sh
checks emitted opcodes and exact hardware behavior, independent of source
lowering. Both scripts preserve raw evidence with OUT set.
