# Terminal ABI ALU retarget (separate follow-up)

This is an independent follow-up to the exact primary range study
commit 32f4d0964a9115eaa3a539c4a165025098b341d1. An exact terminal
register-register ADD/SUB/MUL with a subsequent plain MOV to an ABI
return register and exact RET can instead write directly to the return
register. It runs after earlier terminal fusion opportunities, only
for u32/u64 straight leaves. It checks both instruction widths,
the exact source of the redundant ABI copy, caller-saved destination,
and excludes narrow copy/unknown/control-flow cases. It does not alter
the verification policy. The changed executable bytes are proved.

M4 Max, native 30 retained rotations of 1M calls per arm, same
independent oracle and fixtures as primary study. CSV order:
0=original parent, 1=range pass2, 2=range pass3, 3=tail, 4=Rust.
The time in ms per 1M calls equals ns/call. Dependent input medians:

| Kernel | Parent | Pass 3 | Tail | Rust |
|---|---:|---:|---:|---:|
| affine_sum | 3.0897 | 3.0736 | 2.8242 | 2.8301 |
| widened | 2.8486 | 2.5840 | 2.5760 | 2.5818 |
| widened_sub | 2.8223 | 2.5912 | 2.5957 | 2.5924 |
| narrow_input | 2.3177 | 2.3178 | 2.3179 | 2.3178 |
| narrowed | 3.0651 | 2.5496 | 2.2975 | 2.2953 |
| branch | 2.3469 | 2.3414 | 2.3481 | 2.5768 |

The narrow path improves 25% cumulatively (9.9% incremental) and
matches Rust. Terminal affine path improves 8.1% against pass3, though
an independent MADD fusion may supersede this opportunity. Wider
kernels shrink from four to three instructions but show no distinct
incremental speed gain in this test. Throughput mostly unchanged;
no program-level speed claim. The branch fallback and unknown-high
control bytes remain unchanged.

Cold compiler library checks 127 admitted, 0 rejected, 0 holes.
Affine, range and explicit add/sub/mul/signed-fallback real object
proofs each 3 admitted, 0 rejected, 0 holes. Exact guards 43/0/0; six
deliberate mutants refused (three original and three new tail guards).
7,867,950 native independent oracle comparisons pass per timing mode;
additional explicit operation smoke passes 1,048,900 checks. Signed
fallback stayed unmodified. No iOS experiment.

To reproduce run primary study run.sh at its exact commit; pass that
receipt directory to run-tail.sh at this follow-up commit. The provided
receipt controls must originate from that exact study, not a later
integrated compiler.
