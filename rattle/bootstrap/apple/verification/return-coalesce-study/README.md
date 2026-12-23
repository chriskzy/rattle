<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Coalesce the final ABI move in a complete verified leaf export

`Scalar.coalesce_export_return` accepts only the entire 12-byte pattern
`independent-destination immediate ALU write; exact MOV result; RET` for
unsigned u32/u64. It changes the result register to w0/x0 and removes MOV.
It cannot match a branch, a longer fragment, the wrong move or return,
callee-saved/SP destinations, signed/other-width results, or MOVK. There
are no internal branch targets to repair. Ordinary AnTT object checks
still verify the actual emitted bytes against MIR, including the ABI.
This is executable compiler lowering (not the preceding diagnostic
hand assembly). General Stage0, framed mains, and other leaf shapes are
unchanged.

Cold Apple library: 127 accepted, zero rejected/holes. The guard study
admits 20 declarations, two mutated guard/encoding rules refused. Eight
individual division/remainder exports, one 12-export arithmetic fixture,
and two additional second-argument exports accepted 3/0/0 each. Six
multiply/add/sub immediate functions shrink 3→2 instructions; six
fallback/guarded functions retain identical instruction bytes. Non-power
div/rem objects unchanged byte-for-byte from exact prior head. Native
oracles: 6,296,064 checks per div/rem benchmark mode, 1,573,224 arithmetic
checks, 524,288 second-argument checks. All 30 Mac regression generated
artifacts admitted (7 mains, 13 objects, 10 linked C/Swift); native
C/Swift and I/O checks passed. No iOS test in this pass.

## Results (M4 Max)
Exact parent `095682632007` vs candidate vs Rust `-C opt-level=3 -C
target-cpu=native`, identical C harness and semantics. Thirty retained
rotations, 1M calls each, dependent-chain and independent-input throughput
are separate tests. A second rotation after regression completed confirms
the prior 32-bit gap is removed. Final dependent latencies (ms):

| Kernel | Parent | Candidate | Rust |
|---|---:|---:|---:|
| u32 / 256 | 1.9845 | 1.7363 | 1.7342 |
| u64 / 2^32 | 1.3593 | 1.3575 | 1.3576 |
| u32 / 2^31 | 1.7961 | 1.5739 | 1.5754 |
| u32 % 256 | 2.0681 | 1.7968 | 1.8025 |
| u64 % 2^32 | 1.5395 | 1.5243 | 1.5383 |
| u64 % 2^63 | 1.5663 | 1.5713 | 1.5649 |
| u32 / 3 | 3.8180 | 3.8015 | 2.5428 |
| u64 % 5 | 4.5891 | 4.5723 | 3.0740 |

Six power-of-two cases match Rust within ~1% paired median noise; three
32-bit cases improve ~11–13%. Immediate add/sub/mul cases also reach
same-control parity; independent arithmetic throughput differences are
small. Non-power cases still ~49–50% slower in dependent mode (despite
independent throughput leading Rust, which already occurred in parent).
No pooled score or whole compiler parity claim. All raw CSV arms are
0=exact parent, 1=generated candidate, 2=Rust. First and final files are
separate rotations, not interchangeable samples.

Run `run.sh EXACT_PARENT_WORKTREE` with `ANTT` pointing to the built
checker. The benchmark uses the prior study's unchanged default mode,
with `ALL_BASELINES` explicitly enabled because both parent and candidate
now compile remainder. See `../lean-arithmetic-study/` for independently
proved new arithmetic candidates and actual source formula experiments.
