<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Competitive performance program — 10 independent routes

Goal: make representative Apple-native Rattled workloads 20–50% faster in
throughput than the strongest equivalently optimized Rust control wherever
feasible. No blanket claim, extra spend, weakening of proof or production
release follows from the target. Treat the 24-hour program as a first
engineering timebox; report remaining gaps rather than promising completion.

## Measurement contract
Freeze matched semantics, input data, overflow/FP contracts and proof
obligations. Report five distinct dimensions: actual source workload CPU,
wall, native leaf/kernel throughput, code generation/proof wall, and real
end-to-end application. Compare actual original Mac fork and strongest current
Rattled as well as native Rust/Clang controls. A throughput ratio `Tbase/Tnew`
is not the percentage reduction `(Tbase-Tnew)/Tbase`. Never conflate safe
Rust scalar with a differently specified vector or relaxed FP algorithm.

A strong observed full FP source control is CPU 2.872 ms vs Rust 1.364 ms;
20%/50% Rust throughput advantage requires <=1.137/0.909 ms (60/68% less
CPU than latest candidate). Cold and warm full application controls separate
startup and I/O. Another cross-block fixture is 23.686 ms vs NEON Rust2.1335;
engineering attention should target algorithm and vector lowering, not just
one instruction. These examples are not an aggregate benchmark score.

| # | Lane | Existing evidence and next implementation gate |
|---|---|---|
| 1 | Proof-guided bounds, alias and trap erasure | Guarded arbitrary row extent/disjointness proof and exact tile tail already studied. Complete code fetch + prelude; bind actual typed source with negative overlaps, OOB, zero trip, wrap, trap order and fallback. |
| 2 | Whole-loop NEON fusion and tiling | Verified Adler/reduction/packed INT4×INT8 arithmetic and independent accumulators. Extend to arbitrary typed contiguous regions and strict FP maps, no reassociation unless explicit contract, exact scalar remainder. |
| 3 | Algorithm substitution | Fixed recurrence exact 503x but too narrow. Generalize induction/closed form and prefix or incremental computation; choose by actual cost, preserve arbitrary inputs/counts. |
| 4 | Whole-program specialization | Structured local propagation 4.6–4.7x source wall and full source behavior research. Reuse portable existing optimizing passes; prove scoped inlining, aggregate scalar replacement and temporary elision across source effects. |
| 5 | Offline superoptimization | Untrusted search + small exact validator; generate bitvector arithmetic, shift-add, mask and branch variants. Start common count-ones with data-dependent loop vs fixed SWAR/NEON; separate arithmetic, native candidates and actual codegen proof. Reject counterexamples and held regressions. |
| 6 | Profile-driven multiversioning | Explicit static latency policy; no universal policy. Measure scalar/vector/small-large crossover, independent accumulators and alignment. Freeze cost profile and verify guard predicates and safe fallback. |
| 7 | Validated register allocation | Typed scalar promotion and removal of copy homes, actual relational source proof under Darwin accounting. Cache values in volatile FP/GPR registers across dead scopes, then check generic live interval assignment/edge moves/call clobbers and spills. |
| 8 | Data layout and memory locality | Native direction-safe paired copy and typed tiles, actual assignment has four aggregate transfers; prove removal of fresh staging temporary with exact alias/observation checks. Continue mmap/arena lifetime and checked zero-copy contracts. |
| 9 | Native bulk kernels | Compare matched Rust NEON, Apple Accelerate where FFI contract can be proved, scalar and native arm64. Treat packed matrix/copy/FMA semantics individually, exact rounding/overflow and alignment; no API speed assumed. |
| 10 | Proof architecture | Whole cold project mode 1,663 declarations 0 holes in ~47s with false theorem and mutated byte rejection. Keep fast verified baseline, candidate validator, dependency-aware checker identity/caching, explicit Darwin/Linux page/ABI contracts; prove no skipped modules. |

Every lane has planned, algebra/proof, native exact artifact, paired benchmark,
source integration, independent replay and retained/rejected classification.
Do not score a proof-only or native standalone experiment as a compiler gain.
Prior drafts, raw negative results and source cutoff are preserved.

## 24-hour first pass
1. Establish the actual representative suite and profiles (scalar dependency,
   integer/bitwise, NEON maps/reductions, quantized dot/matrix, memory copy,
   strict FP, common runtime ops, compile/proof and representative full-source).
2. Run parallel independent candidates where resources permit; time only
   when measured CPU and GPU load are suitable. Use proof-directed search
   and independent falsification, not just many unchecked variants.
3. Compose individually supported candidates in distinct orders; validate
   exact current artifact and interactions rather than additive speed claims.
4. Hold new shapes, larger sizes, arbitrary contents, error paths and source
   cases apart until evaluation; report losing cases and platform limits.
5. Produce a reproducible scorecard by task, exact evidence, proof scope, Rust
   ratio, remaining blockers. Morning checkpoint even if target not reached.

References: Souper (https://research.google/pubs/souper-a-synthesizing-superoptimizer/)
is inspiration for untrusted search; Alive2
(https://pldi21.sigplan.org/details/pldi-2021-papers/5/Alive2-Bounded-Translation-Validation-for-LLVM)
is a bounded LLVM validator, not adequate by itself as an unbounded Rattle
proof. LLVM vectorization (https://llvm.org/docs/Vectorizers.html) illustrates
runtime disjointness checks; Rattled should erase such checks only with valid
source preconditions. Apple Accelerate
(https://developer.apple.com/documentation/accelerate) supplies native bulk
operations, but any adoption still needs an explicit semantic/FFI contract.
