# Verified strict scalar binary32/binary64 square root, Apple ARM64

This adds a single format-parameterized typed frame, exact MIR result and
compiler continuation path for strict FSQRT, preserving separate input
and output home ownership and native default FPCR. The result uses the
existing IEEE root operator and rounder (2271 binary places plus sticky
root bit). Inexact status compares the rounded root squared against the
input as exact rationals. Finite positive in-format inputs cannot overflow
or underflow their square roots; negative nonzero inputs including negative
infinity give canonical quiet NaN and IOC. Both signs of zero survive.
NaN payload/sign survive, signalling NaNs quiet and raise IOC. FPSR is
cumulative OR; nondefault FPCR is not modelled by this promotion.
Strict source invalid results are MIR faults, not a claim of a hardware
trap on a default nontrapping FPCR. SIMD roots and FMA contraction are
not part of this path.

Native independent exact integer oracle checks squared midpoints without
host floating arithmetic. 416,256 cases across every source exponent
and both input signs, NaN/subnormal corners and deterministic random
values. All 832,512 actual output/FPSR comparisons passed using native
encoder bytes and separately compiled Rust. Both leaves, FSQRT plus RET,
are instruction-identical Rust. Encoder and 53 independent model sample
proofs pass cold, zero holes; machine/MIR9/0/0, Darwin37/0/0,
generic frame17/0/0, source7/0/0, Control74/0/0.

Cold verified signed Stage0 image passed 24 exact boundary cases and
262,144 checksum operations (131,072 inputs per format), exit37.
Backend64/0/0, image9/0/0, gate16/0/0; zero skips/stubs; codesign verified.
Actual binary contains 13 FSQRT S and 13 FSQRT D instructions.
SHA256 5665ef608eb6747a19794c29382616d9b5b73b81c085c83f01de499bbba5f59a.

Matched benchmark 15 rotating process launches: 13.769083ms Rattle,
3.450875ms Rust (3.99x slower; source surrounding stack/home handling
is still the bottleneck, not the FSQRT instruction). Raw data:
launch-timings-m4.json. No prior supported source denominator; no
end-to-end speedup claimed. Native leaf machine instructions are identical.

Run check.sh with ANTT, Bash5/GNU tools on PATH, and a fresh OUT folder.
Native fixture under compiler/backend/refinement/arm64/tests/fp-root
can be rerun separately. OUT preserves raw receipts.
