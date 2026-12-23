<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Range-aware narrowing and copy specialization (Apple leaf compiler)

Three cumulative refinement loops, against exact `3e4d1f11b17e` parent and
optimized native Rust of identical arithmetic. Each emits actual source-
compiled Mach-O objects, not standalone hand-assembled binaries.

1. Combine adjacent 32-bit zero-extension/copy chains where the first
   destination is dead after the second instruction. Full-value `UBFX Xd,
   Xs,#0,#32` followed by `MOV Wt,Wd` can become `MOV Wt,Ws`.
2. Forward the low word into unshifted W-register ADD/SUB/MUL and copies,
   again only if the original temporary is dead or overwritten by the
   consumer. Self moves can disappear when the consumer already truncates.
3. Allow wide consumers only when a prior W write or known-range copy
   guarantees source high bits are zero. A wide write otherwise invalidates
   that range fact. ABI inputs remain unknown; no new assumption is made.

Only a complete straight-line leaf export is eligible; any branch, unknown
instruction in the read/liveness scan, or callee-saved destination refuses
the candidate. The exact exported byte check against MIR stays mandatory.
The analysis is intentionally conservative: it does not solve generic range
analysis, arbitrary contracts, or branches, and does not change Stage0.

## Verified comparisons (M4 Max)

Final same-process five-arm rotation (30 retained, 1M calls per arm, ms).
All stages independently pass actual object verification for the affine
formula and 5-function range fixture (3/0/0 each). The fixture includes
adversarial unknown high input, branch fallback, both operand orders and
arithmetic overflow. All 7,867,950 native comparisons per final mode pass
(1311325 per function), independent oracle plus edges. ARM64 object bytes
show the unknown-range and branch functions are not changed, except symbol
addresses as surrounding functions shrink. No iOS run. Independent Lean
checks eight integer/bit-vector facts and a negative wide-forward example.
AnTT exact guard study verifies the transformation conditions; deliberate
mutants omitting deadness, width-range or control-flow checks are rejected.

| Dependent kernel | Parent | Pass 1 | Pass 2 | Pass 3 | Rust |
|---|---:|---:|---:|---:|---:|
| affine_sum | 3.0666 | 3.0609 | 3.0641 | 3.0598 | 2.8114 |
| widened | 2.8186 | 2.8156 | 2.8278 | **2.5618** | 2.5601 |
| widened_sub | 2.5637 | 2.5627 | 2.5591 | **2.3294** | 2.3483 |
| narrow_input (unchanged) | 2.1475 | 2.2319 | 2.2470 | 2.1678 | 2.1426 |
| narrowed | 3.0499 | 2.7903 | 2.5378 | **2.5379** | 2.2861 |
| branch (unchanged) | 2.3186 | 2.3104 | 2.3229 | 2.3207 | 2.5481 |

Widened add/sub sequences shrink 5→4 instructions and match Rust within
noise (9.1% faster than parent on these chains). `narrowed` shrinks 4→3
(16.8% faster than parent but about 11% slower than best Rust). Affine
shrinks 11→10→9 instructions, but this independent rotation does not show
robust latency improvement; integer MADD and ABI-result fusion are separate
opportunities. Independent-input throughput has no robust general gain
(identical fallback code variation establishes a noise control). The raw
CSV arms are 0 parent, 1 stage1, 2 stage2, 3 stage3, 4 Rust. Earlier
three-arm CSVs compare parent/current stage/Rust and have 18 retained
rounds; do not pool across rotations. No full compiler or cross-CPU claim.

`run.sh` requires a clean exact-parent worktree and `ANTT`/`LEAN`. Builds
stages in a temporary isolated checkout, then checks both proof suites and
mutants. It should be run on the exact study commit before later source
changes, and the shared branch is untouched.
