# Recursive fixed-frame ARM64 source lowering

Baseline compiler ab20c5bb04cbdffb9b03d53e5c0dd5360bba1bb2; candidate
9e1f306949b13eaa6258e3102b413c2f679f62b2. Source core and application
files are byte-identical for each pair. Six native Stage0 builds all have
empty skipped/stubs lists, signed executable, exit checksum 37, Entering
64 admitted (signed cache reuse), and Image 9 admitted, zero holes (cold
image checks). Candidate cold Control 74 admitted, 0 rejects, 0 holes;
14,359 kernel items independently checked.

This compiler change applies a proved fixed-SP address calculation in
recursive arithmetic and nested memory expressions, when the offset
guard holds. Existing based displacements are preserved. Word-sized
copies reduce to a read plus exact store; original permissions, alias
conditions, state, and bytewise semantics are retained. General copy
sizes and other expression kinds keep their old paths. Generic
entering/calling/storage commands retain their previous lowering.

Current Mac M4 Max 30 independently randomized adjacent launches per
fixture, two repetitions at load ~12 and ~14 (child CPU and wall
measured separately). Median candidate-vs-baseline CPU reductions:

| fixture | first | repeat | wins both |
|---|---:|---:|---:|
| raw | 28.17% | 27.62% | 60/60 |
| identity | 19.19% | 18.70% | 60/60 |
| packed cast | 17.68% | 17.44% | 60/60 |

All paired bootstrap 95% intervals exclude zero. Wall reductions
27.66/27.26%, 19.06/18.56%, 17.52/17.39%. Hot loop instruction counts
724→504, 1129→809, 1286→934; memory operations unchanged 361/582/669.
The prior scalar fixture on historical compiler f242 and the isolated
recursive candidate showed 25.30/25.33% CPU reductions in two 20-pair
repetitions, but still ~26× slower than the scalar Rust workload.

Do not combine these gains with unrelated optimization results or claim
whole-program Rust parity. These are three matched current source
fixtures, one historical scalar fixture, and formal code correctness;
other untested workloads may differ. Remaining pointer-home load/store
traffic is substantial. A cross-statement load-forwarding optimization
requires preserving a proven working-register fact across MIR steps,
rather than a post-link instruction deletion.

## Exact full-source Rust controls (21:15 UTC)
Fresh Rust 1.91.1 `-C opt-level=3 -C target-cpu=native` and the **exact
signed current Rattled source executables** (byte-for-byte previous measured
`9e1f3069` candidates, verified on integrated `f51272b19`). Same one million
wrapping accumulation iterations, same evolving input and checksum 37,
independent Python numeric/IEEE oracle. Rust identity uses explicit
four-lane load/store that the optimizer may eliminate; cast has both idiomatic
scalar and explicit NEON. Twenty-five randomized adjacent launches per
variant after warmup; measured process CPU and elapsed wall separately.

| Fixture | Rattled CPU ms | Rust scalar CPU ms | Rust explicit NEON CPU ms |
|---|---:|---:|---:|
| raw | 58.293 | 2.458 | — |
| identity | 104.836 | 2.366 | — |
| cast | 134.909 | 3.015 | 2.183 |

Wall medians 59.524/3.676, 106.269/3.527, and
136.296/4.294/3.461 ms respectively. The exact current source CPU gaps
are ~23.7×, ~44.3×, and ~61.8× versus best matched control. These remain
after the very real 17–28% improvement from preceding Rattled, and are
not compatible with a claim of general Rust parity. Sample load decreased
from ~16 to ~14; repeat under controlled resource load for strong timing.
This is not an isolated hardware instruction benchmark.

Reproduction: compile `rust-reference.rs` four times with the flags above
and `--cfg raw`, `--cfg identity`, `--cfg cast_scalar`, `--cfg cast_neon`
to executables named accordingly. Give `time-rust-reference.py` that
directory and a directory containing raw/program, identity/program and
cast/program (same original source inputs and verified image).
Raw measured samples are in `rust-reference-results.json`.
