# u32 reciprocal division/remainder experiment

This proof-backed candidate replaces literal unsigned u32 divisions by 3, 5, 9,
10, 12, 13, 17, 255, 257, 1000 and 65535 with constant multiplier, UMULL,
LSR, and (for remainder) MSUB. Power-of-two and other inputs use existing
lowering. The exact parent for the initial comparison is 0956826320077db69bb84a0479497081b1ded3cc.
All 27 exports verified (AnTT 3/0/0); includes reuse and branch cases, plus /7,
%7 and signed division fallbacks. Cold Lib 127/0/0. Decoder and incorrect
reciprocal mutation tests reject changed semantics without holes.

Matched native Mac M4 Max benchmark rotates parent/candidate/rustc -O3 native,
6 warmups, 24 measured batches of 500,000 calls. Each mode cross-checks
38,345,520 oracle invocations (random/boundary/quotient transitions, branch,
reuse, signed); all passed. Dependent-chain division time dropped 25.9–27.1%,
remainder 20.5–22.3%, yet candidate still 7–16% slower than Rust. Independent
throughput within 3% of Rust but 8–9% slower than the parent for quotient and
2.7–4.8% slower for remainder. This is a latency/throughput tradeoff, not a
universal performance win. The initial candidate is not yet approved for
unconditional default promotion; test narrower ABI return optimization and
consider selection policy before integrating.

`latency-v1.csv` and `throughput-v1.csv` are raw results (op,round,arm,ns),
arm 0=parent, 1=candidate, 2=Rust. A later revision may use a newer exact
parent containing return coalescence; keep its comparison separate.

Rebased tail-retarget candidate v2 on 3e4d1f11b17e9e471383a7df0f6a50138bd1bf99.
It reconstructs the exact whole reciprocal leaf before retargeting only the
last LSR/MSUB to x0/w0. All other shapes remain on normal lowering. This
removes one result move. Matched dependent division now 31.5–34.4% faster
than parent and within 2% of Rust; remainder 24.5–27.3% faster, ranging
from 4% faster to 21% slower than Rust. Independent throughput is still
8.3–12.8% slower than parent quotient and 1.7–4.6% slower remainder.
The v2 raw CSVs preserve that tradeoff even though they nearly match Rust.

## Final policy: explicit opt-in, default unchanged

Use `bootstrap/apple/build.sh --prefer-latency --object macos crate.rt crate.o`.
Verify with `--verify --prefer-latency --object` (or `--linked` for an already
linked executable). The policy is propagated to the exporter, not the proof
checker: the same `verified_exports` theorem checks the selected exact bytes.
The option currently covers only Apple scalar unsigned 32-bit constant
quotient/remainder exports; it is not a general O3, signed, FP, SIMD, iOS
runtime, loop, or automatic per-call profiling feature. Ordinary builds keep
pre-existing throughput-oriented byte lowering. Use separate export units if
one caller requires latency and another requires independent throughput.

Final exact 3e4d1f11 baseline and default object SHA-256 both
`0165027260f633e53b1b94488f2a3e72c317a0a76878f99697463d59c2c978d8`.
Final opt-in and v2 tail-retarget object SHA-256 both
`c327920ebf7b5ca3220d07b72fb7be513bf944f6449075279c42941c3c9562fa`.
Thus the v2 benchmark measures the actual code now opt-in, rather than an
assembly-only prototype. Both compilation modes and exact opt-in verification
passed (3/0/0 each); wrong-policy verification refused (2 admitted, 1 rejected,
0 holes), and attempting opt-in for a main refused at CLI exit 2. Native
linked code returned the expected result and `--verify --prefer-latency
--linked` passed 3/0/0. Cold Apple Lib 129/0/0. Tail guard suite 15/0/0
(including wrong shift, wrong multiplier, width, result move, alias and extra
prefix) and prior root return-coalesce guard suite 20/0/0 both passed.
No iOS device/simulator experiment or whole Mac regression in this isolated
lane; run the full integrated suite before merging/promoting.

## Composed workloads

Two actual four-operation compiled exports isolate inter-operation dependence
from independent division and remainder operations. Default objects byte
match 3e4d exactly; candidate source/object proofs passed. 1,744,230 oracle
checks for each benchmark mode cover random and all 13⁴ boundary combinations.
Matched 24 rotating, 500k-call retained batches (millisecond medians):

| Kernel / harness | Default | Opt-in | Rust | Time reduction vs default |
|---|---:|---:|---:|---:|
| chain4, dependent calls | 6.440 | 4.383 | 4.144 | 31.9% |
| independent4, dependent calls | 2.106 | 1.692 | 1.564 | 19.7% |
| chain4, independent calls | 1.073 | 0.824 | 0.791 | 23.2% |
| independent4, independent calls | 1.052 | 0.667 | 0.657 | 36.6% |

Unlike the single-operation independent-call case, the composed work benefits
in both modes. Rust is still 2–8% faster on these controls; this is not full
application parity. For single-op calls, a purely illustrative additive cost
model gives latency-oriented break-even shares of ~6–9% for quotient calls
and ~2–4% for remainder calls (calculated from v2 medians); neither actual
workload mix nor machine issue overlap is linear, so this is not an automatic
selection criterion. Prefer the option for measured arithmetic-dependent or
multi-operation work, keep default for independent one-op throughput where
UDIV won. An automated selector needs broader workloads, MIR dependency
analysis and profile evidence, not just these two composed kernels.

`run.sh EXACT_3E4D_WORKTREE` with `ANTT` reruns both policies, exact default
comparisons, negative checks and rotations. `summarize.py` prints medians and
the planning-only cost model; artifact hashes and CSVs are committed. The
prior v1 benchmark and v2 benchmark are separate; never subtract between
rotations as a causal speed claim.
