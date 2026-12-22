# Strict explicit scalar fused multiply-add, Darwin ARM64

MIR's existing `mul_add` is exactly a*b+c rounded once. This path lowers
only that explicit operation; it never contracts an ordinary strict
multiply followed by a strict add. Three operand copies may alias one
another, but the typed, bounded destination is disjoint from every input.
Default FPCR is required, and cumulative FPSR is preserved by ORing exact
exception bits. Finite products and addend are combined as exact rationals
before ties-even rounding. This preserves cancellation even when a
separate rounded product would overflow. Invalid zero*infinity and
opposing infinities raise IOC. Native ARM probe established signalling
NaN precedence, addend-first payload selection within signalling/quiet
groups, and zero*infinity overriding a quiet NaN addend (but not signalling
NaN). Underflow uses pre-rounding tininess and IXC. Strict undefined
NaN results are MIR faults; hardware trap semantics are not claimed.
The legacy FMSUB/FNMADD/FNMSUB and SIMD FMA paths are not promoted.

Independent integer oracle, exhaustive 21x21x21 edge tuples per width plus
deterministic broad/correlated values: 84,058 inputs, 168,116 native exact
output and cumulative FPSR comparisons against separately compiled Rust.
270 independent formal sample proofs passed cold with zero holes; both
encoded FMADD+RET leaves instruction-identical optimized Rust.
Machine/MIR10/0/0, source9/0/0, Control76/0/0.

Cold verified signed Stage0 executable passed 24 exact boundary values and
262,144 checksum operations; includes a cancellation case where separate
multiply + add yields zero but fused result is nonzero, and an
overflow-cancellation case. Backend64/0/0, image9/0/0, typed gate21/0/0,
zero skips/stubs, codesign verified, exit37. 13 FMADD S and 13 FMADD D
instructions emitted. SHA256
b36dc7075d38b786dad3657da380ce4882ede1f7b570f8e3d4599f91c96c9de3.

Matched 15 rotating launch rounds: median23.862333ms Rattle, 3.332166ms
Rust (7.16x slower including process launch). Surrounding compiler stack
homes and repeated address/loads dominate, not FMADD itself. No former
verified source baseline; no end-to-end speed gain claim. Raw timings in
launch-timings-m4.json.

Run check.sh under Bash5/GNU tools with ANTT and fresh OUT; the native
fixture under compiler/backend/refinement/arm64/tests/fp-fused checks
exact hardware and emitted machine bytes independently. OUT retains
receipts.
