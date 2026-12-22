<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Four proof-directed performance lanes, three refinements each

Prioritized by likely effect and achievability, on M4 Max. Baselines for
individual feature trials fixed at exact `3e4d1f11` where applicable, with
matched Rust -O3 native control. Timings are independent rotations of same
semantics and are not additive speedups. AnTT checks exact emitted bytes;
Lean equivalence nominates candidate math but is not a substitute for the
object checker. Retain only evidence-supported features; explicit opt-in
where a throughput/latency trade-off remains. Full Linux→Mac port capability
matrix: [PORT-MATRIX](lean-arithmetic-study/PORT-MATRIX.md).

| Lane / refinement | Evidence vs baseline | Decision |
|---|---|---|
| 1. Reciprocal div/rem, v1 | 11 full-range u32 reciprocal pairs; dependent division 25.9–27.1% faster, remainder20.5–22.3%, still behind Rust; independent throughput slower than parent | Rejected as default |
| 1. v2 tail retarget | Exact ABI result, dependent division31.5–34.4% faster, within2% Rust; remainder24.5–27.3% faster. Independent leaves still trade off | Retain candidate, measure composed workload |
| 1. v3 explicit latency policy | Default byte-identical in isolated trial; composed chain/independent kernels19.7–36.6% faster,2–8% behind Rust; leaf throughput regressions remain | Opt-in `--prefer-latency --object` only; no default regression claim |
| 2. MADD, v1 | Decoder and terminal move shape; direct leaf missed pattern and affine proof rejected | Negative evidence retained; no rejected binary timed |
| 2. v2 accumulator-first/direct-result | Two reverse-order products fused, both affine formulas admitted; composed ~7–9% faster vs parent | Retain narrower path subject to exact integrated regression |
| 2. v3 either order + MSUB | Both orientations and accumulator-minus-product; guard mutations refused, exact final source proofs; composed final ~8–9% faster, within noise of best Rust widened formula; simple calls within noise | Retain shape-checked fusion, no global FP claim |
| 3. Range, v1 copy chain | Remove redundant low-word copy; narrowed dependency −8.6%, affine −2.5% in first rotation | Retain guarded copy change |
| 3. v2 low-word consumer | Forward source into 32-bit ALU; narrowed dependent chain improves further | Retain when liveness and widths proven |
| 3. v3 known-zero wide consumer | Final matched narrowed −16.8% time (still11% behind Rust), widened/sub −9.1% and near Rust; independent throughput noise | Retain range specialization before ABI/MADD rewrites; verify integrated output |
| 4. Loop certificate, pass1 | Original simple63 machine+actual MIR symbolic step, compositional induction and exact Mach-O direct certificate; no increased evaluator cap | Experimental proof path; no automatic rewrite claim |
| 4. Pass2 | Candidate fixed-count 1000 previously unsupported by parent; exact 40-byte emitted object verified under direct certificate | Extends certified feasibility, no parent throughput claim |
| 4. Pass3 | Original 1000-loop MIR verified against 2-instruction affine machine bytes; ~503× faster than actual retained loop, ~0.5% slower than Rust (noise) | Direct checked certificate proof artifact, not automatic compiler recognizer; integrate only after finalized tests |

Raw study directories in this branch:
[constant div32](constant-div32-study/README.md),
[MADD](madd-fusion-study/README.md),
[range](range-specialization-study/README.md),
[Lean algebra](lean-arithmetic-study/README.md).
Loop third-pass evidence is under active isolated review and not yet present
in the shared branch. The 12-row investigation is scoped to these trials;
not 12 proven optimizations nor full production compiler feature parity.
