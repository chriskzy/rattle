<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Three multiply/add fusion refinements (actual source compiler)

Baseline is exact `3e4d1f11` with Rust `-C opt-level=3 -C target-cpu=native`.
The pass is a post-emission leaf optimization on a whole straight-line
export, never on a branch/loop or arbitrary mid-block fragment. It matches
exact MUL + ADD or MUL + SUB with one use of the product, an optional
exact ABI move, and RET; prefix instructions must decode as ordinary
caller-saved register writes. Exclude duplicate product, wrong subtraction
order, signed/narrow results, width mismatch, SP/ZR operands and writes to
callee-saved registers. Integer wrap semantics are preserved; actual
floating fused arithmetic would require separate rounding proofs.

1. Initial pass matched `MUL; ADD; MOV; RET` only and decoded summands in
   product-first order. Cold library admitted after placing new decoder
   after legacy operation path; six simple exports passed but were
   unchanged (already direct result); affine proof was rejected due to
   summand order. No rejected artifact timed or retained.
2. Accumulator-first decoder, direct-result and moved variants. Both
   unsigned reverse-order examples now emit one MADD then RET; affine
   examples admitted and shrink. Product-first and MSUB not yet covered.
   `pass2.patch.b64` (decode with `base64 -D`) retains the exact intermediate source change from baseline.
3. Explicit instantiated unsigned add-commutativity proof facts preserve
   the machine proof for both orders, and also fuse `acc - product` via
   MSUB. Exact decoder helper proof for all admissible register indices;
   default fallback retained. Initial generic full decode proof exceeded
   its solver assumptions and was replaced by a theorem for the precise
   decoder helper; emitted objects still independently check full decode.

Cold Apple lib 127/0/0, guards 18/0/0, three deliberately wrong fusion or
encoding mutants rejected. Exact final combined 9-export object and both
affine objects each 3/0/0. All six arithmetic benchmark cases match C
oracle: 5,774,714 per mode, dependent and independent. Simple call-inclusive
MADD/MSUB latencies/throughput remain approximately unchanged (within
noise) despite eliminating one instruction; not a standalone speedup.

## Representative composed affine workload

M4 Max, two independent rotations of nine arms, 36 retained rounds of 1M
calls, dependent input. Each rotation checked all 2,509,839 oracle cases.
The exact parent/same Rust widened+split formulas+ordinary Rust loop share
all inputs and semantics; Lean proofs in `../lean-arithmetic-study`.

| Formula variant | First rotation ms | Second ms |
|---|---:|---:|
| Rattled parent wide | 3.0377 | 2.9548 |
| Rattled parent split | 3.0343 | 2.9542 |
| Pass2 wide | 2.8198 | 2.7191 |
| Pass2 split | 2.7643 | 2.7044 |
| Pass3 wide | 2.7617 | 2.7204 |
| Pass3 split | 2.7791 | 2.7081 |
| Rust wide formula | 2.7554 | 2.7139 |
| Rust split formula | 3.5071 | 3.4238 |
| Rust ordinary loop | 3.2626 | 3.1875 |

Pass2/3 wide 11→9 instructions; split path removes the multiply/add/move
sequence. Final best measured variant is 8–9% faster than exact parent,
within timing noise of Rust's best widened formula, ~15% faster than Rust
ordinary loop. Pass3 extends applicability rather than improving composed
latency further. These are *verified source formulas*, not automatic loop
elimination or evidence of overall Rust parity.

`run.sh` takes a clean exact-parent worktree and a second isolated
exact-parent worktree with the decoded `pass2.patch.b64` applied. All versions' source and
objects are rechecked by AnTT. Simple CSV arms 0=parent,1=pass2,2=final,3=Rust;
MSUB omits arm1. Affine CSV arms 0–8 are exactly the table. No changes to
existing proof limits or machine trust assumptions.
