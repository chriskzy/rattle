# Strict scalar FP32/FP64 add, subtract, multiply, divide

This lane adds shared exact-rational default-FPCR scalar arithmetic and
promotes a checked typed source path for strict add/sub/mul/div. Two
input scalar home copies may refer to the same local; output must be
distinct and its type, byte width and bounds must match. No narrowing, FMA, any_nan, alternative FPCR mode, SIMD arithmetic or alias
destination lowering is promoted.

Model:
- Exact signed rational or special result. Add/sub/mul value agrees with
  existing RattleIeee operator, proof exact_matches. Round uses the
  existing ties-even function, not a second approximate arithmetic.
- Explicit default-FPCR state transition, sticky FPSR OR, preservation
  of all non-destination architectural registers and memory.
- ARM underflow is detected before rounding. Actual hardware product
  minimum normal × nextdown(1) rounds up to min-normal but raises UFC+IXC;
  exact subnormal does not raise either. Overflow of a finite result
  raises OFC+IXC. Inexact without tiny/overflow raises IXC.
- NaN handling: first signalling operand, then first quiet operand,
  preserves sign and payload and quiets sNaNs, sticky IOC. Invalid
  non-NaN operations (0×Inf, opposite infinities on add, equal
  infinities on sub) return default canonical quiet NaN + IOC.
  Subtraction does not change selected NaN's sign.
- Source strict result NaN is a MIR fault; proofs do not treat the
  hardware NaN payload as a legal strict MIR result or promise to emit
  a runtime trap. Other finite or infinite results match every output bit.
- Nondefault FPCR is rejected in machine model rather than asserting
  incorrect nearest-even/gradual-underflow behavior.

Type and continuation proof:
FloatArithmetic recognizes exact strict scalar copy operands
(binary32 or binary64), computes three validated frame addresses,
loads into S/D0 and S/D1, arithmetic instruction writes S/D0, stores one
width-matched result. FloatArithmeticFrame accounts for access rights,
full state preservation and exact write bytes; FloatArithmeticHolds
connects source value encodings to those bytes, FloatArithmeticSource
proves missing operands and strict NaN faults and normal typed continuation.
The recognizer declines destination alias; no load or store outside
checked frame rights. Existing integer/scalar-widen paths keep priority.

Cold model 23/0/0; 26 model edge checks; complete state 6/0/0, Darwin
37/0/0, full ARM tests 280/0/0. MIR bridge 7/0/0, typed recognizer 18/0/0,
recognizer gate20/0/0. Control 70/0/0 using an empty dedicated cache,
reported nothing from cache. No proof/gate caps changed.

Source fixture exercises 16 boundary cases and 196,608 strict operations
in distinct FP32/FP64 paths, checks independently derived integer-oracle
modulo-32/64 checksums. Native leaf fixture compares real instruction
bytes derived from checked AnTT encoder against optimized Rust and an
independent integer min-subnormal-unit oracle, including sticky FPSR
and NaN selection. All source and native benchmark results below refer
to actual passed tests, not model availability alone.

## Baseline: prior add/sub/mul verification and measured result

Actual signed Stage0 source executable passed 16 exact edge values and
196,608 checked arithmetic inputs (exit 37). Cold backend64/0/0 and
image9/0/0, zero skipped/stubbed functions, signed code verified,
recognizer gate20/0/0. Disassembly contains 22 native instructions
(FADD four in each format, FSUB three each, FMUL four each).
Signed executable SHA256:
dbfb6c1b0ce09bcf8739cdd2ab3ec72b62c0a4de366e29f37caba9a1a55dfc50.

The independent native leaf fixture admitted 15 encoder declarations
and 193 independently predicted model comparison declarations with
zero rejections/holes each. All 52,326 independent edge, random,
correlated and exceptional cases matched both implementations' output
bits and sticky FPSR: 104,652 native comparisons. Native checked
encoder and optimized Rust emit instruction-identical two-instruction
leaves for every operation and width (FADD/FSUB/FMUL plus RET).
No default FPCR assumption was used to claim support outside its domain.

Run this source fixture with Bash 5/GNU tools on PATH, ANTT pointing to
the built checker, and OUT set to a new folder to retain the signed
artifact. Run the native fixture under compiler/backend/refinement/
arm64/tests/fp-arithmetic/check.sh separately.

Matched source-loop timing with the adjacent rust.rs control, built
by rustc -C opt-level=3 -C target-cpu=native. Fifteen rotating process
launch rounds with all outputs validated exit37, median 9.946708 ms
Rattle vs 2.766792 ms Rust on M4 Max (Rattle 3.59x slower, launch time
included). Raw timing data preserved in launch-timings-m4.json.
This is source compiler stack-home overhead, not intrinsic FP
instruction speed: the six leaves are identical to Rust. Source
FP32/FP64 arithmetic had no verified baseline on the previous branch,
so no end-to-end speedup is asserted. Bench using bench.py PATH_TO_OUT/scalar
PATH_TO_RUST.


## Division extension

Division uses exact signed rational numerator/denominator and the same
ties-even rounder. Finite nonzero divided by zero raises DZC; infinity
divided by zero raises no exception; zero/zero and infinity/infinity
raise IOC. Finite/infinity returns signed zero. NaNs use the existing ARM
signalling-first payload selection. Overflow, pre-rounding tininess,
inexact and sticky FPSR semantics are unchanged. Default FPCR remains a
required domain; no contraction or reciprocal approximation is used.

Independent fixture (seed unchanged) now covers 69,768 input cases
across all eight leaves, 139,536 actual output+FPSR comparisons with
optimized Rust and independent integer oracle, and 257 independently
predicted model theorems. All pass. Both actual FDIV leaves are identical
to optimized Rust instruction-for-instruction. Explicit FP exception
suite (both widths) is 42/0/0 cold. Source Control checks 70/0/0 and
FloatArithmeticSource 13/0/0 on fresh dedicated cache; prior unchanged
imports can be cache hits. The source fixture contains 24 exact edge
cases and 262,144 checksummed arithmetic inputs; signed native receipt passed (exit37).
Cold backend64/0/0, image9/0/0 and recognizer22/0/0, zero skips/stubs,
codesign verified. Actual binary contains five FDIV S and five FDIV D
instructions. SHA256 a613358a73d169eac7962535b921e0458248bd5ba76f2fa96a56cb5f7fc80990.
Fifteen rotating matched process-launch timings: 11.3115 ms Rattle
versus 2.771167 ms Rust (4.08x slower; stack traffic remains). Raw
division-source timings are in division-launch-timings-m4.json. This
covers a larger workload than the older six-operation benchmark,
so the numbers do not establish a regression or speedup for the old loop.
