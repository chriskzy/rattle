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
