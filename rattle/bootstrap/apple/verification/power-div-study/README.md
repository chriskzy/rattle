<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Eliminate unsigned power-of-two divide and remainder instructions

Apple leaf/object lowering can use UBFM aliases for full-width unsigned
power-of-two constants (strictly between one and the register modulus).
The divisor is represented as a literal in proof metadata, not loaded
into a machine register. For division, LSR replaces MOV+UDIV; for
remainder, UBFX #0 (including UXTB aliases) retains the low bits. Literal
one and non-powers use existing lowering; signed, framed and narrow
paths do not use the new immediate selection. Decoder rules exclude SP
and out-of-range immediates. This is a source compiler change, not a
runtime patch or a general Stage0 optimization.

The previous exact compiler `fe995da08` rejects all four tested remainder
exports, including non-power `%5`, after frontend acceptance. The MIR
requires the discarded quotient to fit. The new unsigned quotient lemmas
prove this, and quotient/result modulo lemmas repair register normalization.
All eight individual exports are admitted by the final proof (3/0/0 each).
The cold library check is 127/0/0, imports accepted; the new LSR and
low-bit semantics mutations are rejected (2/2). No proof budget increase.
Four additional narrow/one-divisor exports are admitted and pass all
590,080 independent checks. The non-power division output is unchanged.

## Benchmarks

M4 Max, exact parent vs final object vs Rust `-C opt-level=3 -C target-cpu=native`,
identical source and C driver; 30 retained randomized-input rotation rounds,
one million calls each. Dependent mode feeds each result into the next
iteration (XOR); throughput mode keeps the next input independent of the
result. All candidates match a C oracle on 262,144 pseudo-random inputs plus
192 boundary inputs per variant and function. 5,246,720 checks per full
benchmark mode, with a second pass independently executing the same checks.
Same inputs are used across variants. No whole application claim.

### Dependent chains, final medians (milliseconds; lower is better)

| Kernel | Parent | Candidate | Rust | Parent time reduction |
|---|---:|---:|---:|---:|
| u32 / 256 | 3.6088 | 2.0674 | 1.8136 | 42.7% |
| u64 / 2^32 | 3.0879 | 1.5657 | 1.5642 | 49.3% |
| u32 / 2^31 | 3.6115 | 2.0687 | 1.8148 | 42.7% |
| u32 / 3 | 3.8842 | 3.8844 | 2.5852 | unchanged |
| u32 % 256 | refused | 2.0816 | 1.8202 | n/a |
| u64 % 2^32 | refused | 1.5470 | 1.5478 | n/a |
| u64 % 2^63 | refused | 1.5522 | 1.5503 | n/a |
| u64 % 5 | refused | 4.6213 | 3.0509 | n/a |

The first separate rotation confirmed roughly 43–49% latency reductions.
Independent throughput differences are only 1–4%; call overhead and
instruction-level parallelism hide most of the dependency-chain gain.
The 64-bit power-of-two cases are near parity within timing noise, while
32-bit cases are still ~14% slower and generic division/remainder is far
slower than Rust's multiply-based constant division. The remaining move
to ABI register x0/w0 and generic constant divisor lowering are concrete
next targets. Do not represent old refused remainder as infinite speedup.

`run.sh` takes an exact prior worktree, requires a built ANTT, and repeats
all source proofs, native checks and matched timings. CSV columns: function,
round, arm, elapsed ns. Division arm 0=parent, 1=candidate, 2=Rust; remainder
arm 0=candidate, 1=Rust. `latency-first-results.csv` contains the earlier
separate division rotation. `dynamic-refused.rt` retains a known unverified
case (the exact parent and candidate both refuse its proof) rather than timing a rejected binary. Neither the long-loop proof
bottleneck nor full Rust parity has been solved here.

Diagnostic only: hand-assembled direct ABI-destination versions remove
`MOV w0,w1`/`MOV x0,x1`. A fresh dependent rotation with the same oracle
and Rust control measured u32 /256 = 1.7892 ms vs Rust 1.8134, u32 /2^31
= 1.8182 vs 1.8204, u32 %256 = 1.8040 vs 1.7989. All fit within ~1.4%
of Rust and timing noise; 64-bit unchanged. These are **not** generated
by the compiler or a proof of the proposed coalescing. They support a next
compiler pass: redirect only eligible final immediate writes to the ABI
result register where control flow cannot skip the write, with exact
object verification and unchanged general fallback. CSV arm meanings
are as above, except candidate is the diagnostic assembly.

Mac regression on final exact source: 30 generated artifacts admitted
without rejection or holes (7 mains, 13 objects, 10 linked C/Swift checks);
native C/Swift and main/I/O suite passed. No iOS run in this pass.
