<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Verified Apple scalar immediate arithmetic

This is **actual compiler lowering**, not the frame-address binary prototype.
The Mac/iOS Apple object/leaf backend now defers eligible u32/u64 literals
through MIR local copies, uses unshifted ADD/SUB immediate when the operand
fits imm12, and selects the LSL alias of UBFM for wrapping multiplication by
an in-range power of two. Signed, narrow, dynamic, large non-immediate and
framed-main paths retain their prior lowering. A deferred literal is cached
on ordinary materialization and live unmodified literals are materialized
before a loop, not repeatedly at its backedge. Strict arithmetic still needs
the existing overflow/range proof. No new unchecked instructions, raised
proof limits or weakened source contracts.

The new decoder helper proves its ADD, SUB, LSL arithmetic for legal
register/constant fields; old decoder classes keep priority. Virtual register
index 32 holds literal proof metadata only, does not emit an instruction or
assert any physical register value, and is restored after hint generation.
The ordinary exact-object proof checks each emitted program. The full decoder
priority proof for all symbolic fields was not separately established;
three changed-semantic decoder mutants are refused by the helper proofs.
The entire Apple library cold check admitted 127 declarations with zero
rejections or holes. No general Stage0, full production compiler or iOS
performance claim.

## Exact machine behavior

At the previous head `4aede695c`, `mul32`/`mul64` loads the constant and
multiplies; the candidate uses a single LSL #31 / #63, then the usual return
move. `add32`, `sub32`, `add64` and `sub64` similarly skip the constant load.
4096, non-powers-of-two, signed arithmetic and dynamic operands retain the
old instructions. The `raw8` loop loses the counter's redundant literal load
and `algebra8` loses the multiply constant plus MUL (replaced by LSL #2).
Both source fixtures byte-identically rebuilt after final lifetime hardening,
as did the immediate edge fixture and manually hoisted loop. Each object's
3/0/0 proof passed. Native 1,573,224 independent oracle checks compared the
exact baseline and final candidate across 12 exports (edge/random values,
guarded strict ops, fallbacks), plus 327,690 independent literal-lifetime
checks for reuse, invariant, branch, direct return and modified induction
variable. The nested Option fixture refuses on both heads, not counted as
verified. Proof receipts in `proof-results.json`.

## Measured speed on M4 Max

Separate 30 rotated in-process batches, 1M calls per batch, identical C
wrapper and checked outputs; Rust -O3 native external ABI control. These
kernel measurements include the function call and pseudorandom input, not
isolated ALU throughput. Two independent rotations show 32-bit power-of-two
multiply 7.0% / 8.1% less time and 64-bit 15.6% / 12.8% less time. Final
candidate medians compared with exact baseline/Rust (ms):

| Kernel | Old | New | Rust | Time difference old→new |
|---|---:|---:|---:|---:|
| mul32 | 1.1695 | 1.0750 | 1.0511 | −8.08% |
| mul64 | 1.2047 | 1.0501 | 1.0349 | −12.84% |
| add32 | 1.0735 | 1.0870 | 1.0362 | +1.26% |
| sub32 | 1.0644 | 1.0615 | 1.0396 | −0.27% |
| add64 | 1.0598 | 1.0565 | 1.0589 | −0.32% |
| sub64 | 1.0546 | 1.0612 | 1.0608 | +0.63% |

The latter four differences are small and not robust performance claims.
The improved multiply kernels are within ~2–3% of Rust in this particular
call-inclusive test; no assertion they are faster across workloads.
Previously matched million-group raw/hoisted tiled source wall times within
process changed negligibly, algebra8 improved ~3% in one rotation. Stronger
matched Rust tiles remain faster; **full-loop parity has not been reached**.

The alternate math variant with 20-iteration verified tiles is admitted on
both baseline and current compiler. In a matched rotation exact old/new
algebra20 = 0.6025/0.6000 ms, Rust same tile 0.3344 ms, Rust full loop
0.5146 ms. Tiling 20 instead of 8 reduces C ABI overhead (0.6883→0.5882 ms
in one run) but this is a source workaround, not proof-limit repair. 25/32
step algebra proofs still hit the existing 32M simp budget. The Apple
machine evaluator's fixed 2,000-step `fuel_limit` and the compiler's `unroll
64` proof generator both need compositional proof support before a genuine
long loop can run in the fast register backend. Don't just raise them.

`check.sh` cold-checks the library and runs three decoder mutants. `run.sh
BASELINE_WORKTREE` builds matched separate objects from the exact prior head
and current compiler, runs native oracles, collects CSVs in a new temp
directory; requires Bash 5, the existing GNU tools, ANTT and Rust/clang.
The 20-tile comparison retained the raw CSV separately from the mixed 8/20
rotation; do not compare between rotations as a causal gain.

Mac regression: all 30 generated verification artifacts (7 mains, 13
objects, 10 linked C/Swift fixtures) admitted with zero rejected/holes;
native Mac C/Swift and main/I/O checks passed. All 7 mains and 13 objects
were also reverified separately after the final source hardening.
