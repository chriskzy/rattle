# Checked SDOT64 native tile and exact MOVI zero

Scope: 64 signed int8 pairs, produce four i32 lane partial sums (each lane
sums its four bytes in each of four vectors, 16 products). Valid readable
64-byte inputs and writable 16-byte output, disjoint in fixture. Each partial
sum max absolute 16*16384=262144, exactly within i32. A later caller may
sum these partials; not part of the leaf. No source compiler/MIR continuation
or automatic selection is added.

The existing ARM64 SDOT model already exists. New narrow vec_zero128 models
only MOVI Vd.2D,#0 (0x6f00e400 + rd), not general MOVI immediates. Exact
32-register encoder/decoder roundtrip, refuse out-of-range32 and nonzero
nearby instruction. The existing executor writes all 128 vector bits zero
and advances PC, no other effects. The AnTT fixture proves all four whole
leaf word lists decode back to the checked instruction lists. The register
arithmetic sequence equivalences are universal over initial machine registers
and rights, to the explicit SDOT and lane-add model expression; preserve
GPRs, SP, FPCR/FPSR, TPIDRRO, memory and saved SIMD registers. Not a full
composed memory-access/ABI proof or source/MIR correctness claim. Loads,
stores, signed lanes and ABI tested natively; native comparison is separate
from model proof.

Four emitted leaves:
* Parallel four accumulators: 21 instructions (single vector loads, DUP zero).
* Serial paired loads: 11 instructions (DUP from WZR).
* Serial paired loads EOR self zero: 11 instructions.
* Serial paired loads MOVI zero: 11 instructions.

The assembler receives only words extracted through the checked encode and
decode roundtrips. No raw opcode patch in positive path. Separate negative
canaries change sign in modeled arithmetic (proof rejects) and SDOT to UDOT
in a generated word (native scalar oracle rejects).

Run with the existing AnTT binary (no cache in proof checks):
```
ANTT=/path/to/antt OUT=/tmp/sdot-check ./check.sh
ANTT=/path/to/antt OUT=/tmp/sdot-check ./negative.sh
```
48 declarations admitted / zero rejected / zero holes; complete existing
ARM64 tests 300 declarations / zero rejected / zero holes.
3,670,268 native lane checks, all 65,536 byte pairs with lane perturbation,
65,536 random tiles/misaligned pointers, edge tiles; scalar signed oracle,
output boundary and input preservation. Actual M4 Apple Clang 21, Rust 1.91.1
-O3 native strong controls (explicit Rust SDOT, both serial/parallel; C
intrinsics produces serial). Raw native-m4.csv, 21 rotated rounds,
same-process hot 64-byte tiles, caller overhead included.

| method | median ns/tile |
|---|---:|
| checked parallel | 1.11667 |
| Rust parallel | 1.03000 |
| C serial | .77333 |
| checked serial DUP | .86000 |
| Rust serial | .77333 |
| checked serial EOR | 3.61667 |
| checked serial MOVI | .77333 |

MOVI serial is 30.7% lower latency vs checked parallel and 10.1% lower vs
checked DUP serial, but **ties** the best Rust and C. The self-EOR variant
is much slower and not selected. The common-language native model can now
encode the exact zero idiom needed to match tuned Rust; source vector
declaration, memory continuation/proof and register-resident longer-loop
selection still missing. No whole-model, compiler or 20% beyond optimized
Rust claim. No default rule or source integration.
