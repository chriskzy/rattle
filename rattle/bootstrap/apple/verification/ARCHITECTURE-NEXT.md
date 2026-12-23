<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Rattled: architecture for verified native performance

## Problem, not a new language
The bootstrapped Mac implementation must remain compatible with the inherited
source semantics and proof contracts. Individual Apple instruction mappings
already sometimes emit the same machine sequence as optimized Rust. The large
source workloads instead repeatedly load and store local homes, materialize
addresses, and reconstruct facts across control-flow boundaries. The measured
research optimization removing 114 typed storage homes and 76 dead copy homes
reduced a larger loop's CPU time 46.0% (82.594 to 44.6995 ms), but the strongest
matched vector Rust control remains 1.9175 ms. A separate floating-point
program improved from about 19.5 to 7.4 ms wall, still ~2.6x matched Rust. These
are distinct workloads and their gains are not additive. The storage research
currently proves original-to-optimized `IsSafe`, not complete `Allows`/trace
preservation, so it is not a general default optimizer.

## Target system

```
Source -> existing elaboration / typed MIR -> effect/provenance analysis
       -> verified canonical SSA-like value form -> generic simplification
       -> region/loop optimizer -> per-target legal machine IR
       -> register allocation + scheduling -> exact object + compact witness
       -> independent checker -> signed executable
```

Preserve the existing MIR and checker as the specification boundary; introduce a
canonical value representation as an internal checked transformation, not as a
replacement semantics or an unchecked side compiler. Reuse the optimizing
backend under `rattle/compiler/backend/passes` and `backend/build` where its
input domain and theorem are portable. The Apple bootstrap control emitter
under `rattle/bootstrap/arm64/backend/src/Control.antt` is an existing checked
fallback, not the right abstraction to accumulate every optimization forever.

## Ranked engineering program

| priority | direction | reason and next acceptance gate |
|---|---|---|
| 1 | Register-resident typed values | Prove promotion for nonescaping homes, reaching definitions/phi joins, exact liveness across loops and block boundaries, spills/caller-clobber handling. Observable memory trace, fault and resource equivalence required, not merely safety. Pass fresh source programs without shape-specific fixtures. |
| 2 | Architecture-neutral optimized MIR | Import existing portable passes; separate pure algebra from effects. Canonical constants/aliases, copy and dead store elimination, loop invariant code motion, scalar replacement. Each pass is independently checked and composable; negative alias, effect, wrap, trap and NaN tests. |
| 3 | ARM64 register allocation and scheduling | A verified linear-scan allocator and interference/liveness certificate, then compare greedy and profile-aware choices; register classes GPR, FP/NEON and ABI. Reduce spill traffic and dependency latency. Independent integer affine, vector reduce, matrix tile and streaming workloads. |
| 4 | Compositional loop and vector lowering | Describe induction, strides, bounds, lane maps and reduction semantics once; reuse certificates across variable trip counts. Fuse loads, arithmetic and stores; eliminate temporary buffers. FP reordering only where original contract explicitly permits it, otherwise preserve rounding sequence. |
| 5 | Target cost and alternative search | Use measured M4 latency/throughput and code-size/footprint rather than fixed instruction counts. Bounded alternative selection: scalar/vector crossover, independent accumulator counts, immediate/fused forms, unroll and layout. Candidate must pass exact semantics and held performance controls. |
| 6 | Incremental proofs | Content-addressed checker, compiler/target ABI, semantic dependency, witness and emitted-byte identity. Independent dependency DAG scheduling; bound parallelism by observed memory. Whole-project mode already admits every local theorem and rejects unrelated false theorem and mutated emitted instruction. No cap raises, flags that evade proof, or unreferenced unchecked artifacts. |
| 7 | Portable platform contracts | Explicit Darwin/Linux implementation of mapping ownership, file and process operations, FFI, clocks, synchronization and errors; public APIs, not Linux syscall emulation where semantics differ. Define and prove platform-specific obligations against one abstract model. |
| 8 | Data layout and memory domains | For tensors/copies use typed slices, alignment and disjointness, batched SIMD, arena reuse, tiles. Measure actual byte traffic, not just instruction count. Verify overlap, tails, memory alias and resource release. |
| 9 | Whole program optimizer and self-host | Share the portable optimization core; bootstrap staged native A64 build against a known good stage0 and prove exact source+artifact. Differential compilation, tests for unsupported operations and independent reproduction. |
| 10 | Reproducible engineering controls | Keep baseline and optimized Rattled, strongest equally optimized Rust, code generation/CPU/Wall and proof costs separate. Freeze correctness seeds before optimization, report all regressions, replay outside initial workload. |

## A small implementation sequence, not a rewrite
1. Qualify the ongoing storage promotion/copy-propagation proofs under the full
   source behavior contract. Preserve failure/resource semantics. Add a generic
   fact lattice: unknown / typed constant / exact value / scoped nonescaping
   location; joins intersect facts, loops reach a fixed point with invalidation.
2. Eliminate stack-home traffic in an independent integer and FP source loop;
   compare a verified register-live region with the strongest vectorized Rust.
   If the optimizer can only recognize one exact program remain opt-in.
3. Represent an allocation as physical locations for live intervals and explicit
   moves/spills. Independently validate no overlapping live values and every
   spill/reload, call clobber and control-flow edge transition. This permits fast
   untrusted search while a small trusted validator discharges actual placement.
4. Extend to vector compute and memory streaming; test strict FP environment,
   arbitrary widths, tails and guard mutations. Integrate general rule only when
   it improves held-out source workload and doesn't regress controls.
5. Reuse that certificate-based region boundary for full optimizer/bootstrap.

Measure time to checked executable and execution time separately. An illustrative
Amdahl bound: a 4x improvement in a region accounting for 75% of total runtime
can produce only 2.29x whole-program speedup. CPU cycle profile and held-out
whole workloads decide which lane is worth further work. Until broad exact
source benchmarks pass, a selected kernel victory is not whole-language Rust
superiority or production-ready Mac/Linux parity.

## Independent adversarial review and revised decision (23:15 UTC)

An independent Gemini 4 Neon XHIGH review of the public-safe architecture
summary challenged the sequencing and the distinction between a verified
search algorithm and validation of its output. It did not inspect source or
benchmark receipts, so its hardware estimates are hypotheses, not measurements.
The following revisions are our engineering decisions:

1. **Two tiers with translation validation.** Retain the verified baseline;
   make candidate optimization, allocation, scheduling and cost search
   untrusted producers of compact relational witnesses. Validate actual typed
   source and output, composed observable behavior, traps and resource
   refinement. Avoid requiring a proof of every internal search choice.
2. **Move proof-erased bounds and multi-lane loops up.** Qualify a generic
   contiguous typed slice region with a trip-count-independent invariant,
   induction and scalar remainder. Validate disjointness, bounds, alignment,
   nontrapping operations, and zero-trip behavior before moving any read,
   fault or write. Compare inherently scalar kernels against equally optimized
   scalar Rust, and vector kernels against safe and explicit vector Rust.
   Strict FP: no reordered reduction or new FMA unless source contract permits;
   preserve FPCR/FPSR, signed zero and defined exception behavior.
3. **Resource refinement, not simplistic equality.** Dead stack homes change
   space demand; register allocations can introduce spills. Use the actual
   platform accounting and checked resource contract. The original `IsSafe`
   premise alone is not an equivalence witness. Check observable behavior
   (`Allows`) and resource, fault and trace obligations, with explicit platform
   page/ABI facts and independent negative controls.
4. **Portable ABI and proof scalability from day one.** Separate target
   independent transforms, target legality and cost profiles, Darwin/Linux
   host and ABI differences, and object packaging. Proof dependency identities
   and independent validation enable incremental/parallel checking; no false
   theorem may be silently omitted. Do not overfit M4 performance guesses.
5. **Prioritize general source and portable optimizer reuse, not a wholesale
   replacement.** Selective inlining, aggregates, controlled specialization and
   validated register allocation across calls follow the relational core.
   Wide vector library combinators can provide useful semantics today while
   generic source lowering matures.

New current scoped evidence since the review input: structured-control FMA
source 4.59–4.72x faster wall, still 1.61–1.65x slower than optimized matched
Rust; cross-block promoted/swept source research 3.66x faster CPU vs its own
parent, still 11.1x behind matched NEON Rust. Its independent cold original
source-to-optimized `Allows` and native observable transfer passed under
actual Darwin 16KiB resource accounting and original `IsSafe` premise;
unchanged 4KiB accounting refused the proof. Keep the scope and conditions
explicit. Exact universal architecture work remains pending.

Next three gates: (A) independently verify relational promotion and resource
transport on multiple non-vectorizable held source programs; (B) implement
bounded, proof-erased contiguous hot region with actual emitted NEON and exact
source, negative controls for overlaps, zero sizes, overflow and IEEE flags;
(C) validate physical locations across call clobbers, spills and join moves
with explicit Darwin/Linux ABI profiles. Measure execution CPU and wall,
kernel vs end-to-end, proof cost, data volume and fair controls separately.
Do not promote on an instruction count or a result from a single function.
