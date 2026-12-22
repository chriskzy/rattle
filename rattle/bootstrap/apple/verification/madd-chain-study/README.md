<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Four-product integer dot: three exact source compiler refinements

M4 Max, macOS 27.2.1, 22 December 2026. Baseline is the exact
`026393e60b842aeea4d87e36cc46fbe9b707d4f4` Apple scalar object
compiler. Both ordinary `.rt` exports accept eight full-word arguments
and return the four products' sum modulo 2^32 or 2^64. No narrowed
arguments, range promises, or change to the source/application ABI.
The same ordinary Rust formula uses `wrapping_mul` and `wrapping_add`,
compiled `-C opt-level=3 -C target-cpu=native`. Three separately scheduled
native Rust controls use explicit ARM64 instructions and exactly the same
function ABI. They are necessary controls, not artificially slowed stock.

1. **Interior multiply/add fusion.** The old rule only fused the terminal
   multiply-add. A new independent pass checks a complete straight-line
   leaf and exact same-width register encodings. It may discard the
   product destination only when the following sum overwrites it or the
   suffix contains no read before overwrite/return. Exact successor
   MADD/MSUB read all three input registers. Unknown instructions,
   branches, duplicate product operands, reversed subtraction, mixed
   widths and callee-saved destinations refuse the rewrite. The default
   source result shrinks from seven to five instructions. No repeatable
   latency improvement in this exact workload.
2. **Balanced latency schedule (historical candidate).** Recognize the
   exact four-product chain with all multiplicands original ABI inputs,
   no prior register overwrite on a future operand, and one live result.
   Two independent MUL/MADD chains then ADD have six instructions but
   a shorter dependent path. This candidate is retained in
   `pass2.patch.b64`; the final policy also uses it when the first product
   does not uniquely consume x0. Initial u32 generated-object proofs
   rejected the re-associated expression; normalization to left-
   associated modular addition discharged the proof, without raising
   the existing checker limits or weakening source or machine claims.
3. **Return-dependency-aware schedule (final `--prefer-latency`).**
   If the first product uses x0 and no later product uses x0, accumulate
   the other three products independently before the final MADD reads
   the returned-value input. This is a rotation of the same modulo-word
   sum; the exact instantiated `rotate_dot_terms` lemma verifies the
   emitted code. General four-product balanced fallback remains when
   the original operand shape does not meet the late-first guard.
   No floating operations, vector intrinsics or arbitrary assembly
   calls are introduced by this pass.

## Measured results: call-inclusive CPU nanoseconds per dot

Two separate randomized rotations of 36 rounds over eight matched
variants. One million calls per timed observation. Each rotation checks
200,000 input vectors against independent wrapping C arithmetic
for each width/arm, including generated edge combinations and PRNG inputs
(6.4 million arithmetic checks over both rotations). Each timed result
also checks its complete accumulated checksum. `dependent=1` feeds the
previous output back as argument x0; `dependent=0` uses four independently
accumulated calls. Wall and thread-CPU timestamps retained in `final-1.csv`
and `final-2.csv`. The latter is the metric in this table.

| Variant | u32 dep round 1 / 2 | u64 dep round 1 / 2 |
|---|---:|---:|
| Exact baseline Rattled | 1.5859 / 1.5849 | 1.5873 / 1.5864 |
| Pass 1 default | 1.5865 / 1.5886 | 1.5892 / 1.5886 |
| Pass 2 balanced | 1.3272 / 1.3272 | 1.3275 / 1.3275 |
| Pass 3 final latency | **1.0690 / 1.0690** | **1.0715 / 1.0691** |
| Rust native O3 | 1.5861 / 1.5860 | 1.5888 / 1.5885 |
| Rust explicit balanced | 1.3274 / 1.3272 | 1.3282 / 1.3283 |
| Rust explicit late, parallel | 1.0688 / 1.0687 | 1.0694 / 1.0691 |
| Rust explicit late, serial | 1.0690 / 1.0690 | 1.0693 / 1.0723 |

Final dependent latency is 32.5–32.6% lower than the original Rattled
formula, about 48% more dependent calls/sec. It also lowers latency by
about 32.6–32.8% versus the unchanged normal Rust source. **It matches
rather than exceeds the strongest equivalently scheduled Rust native
control**, which emits the exact same words for the serial late schedule.
All independent medians are approximately 0.605–0.609 ns/call: no
meaningful independent-throughput gain. This is a narrow source-selected
optimization, not a whole-compiler, model inference or video benchmark.
The original signed int8 grouped SDOT source lowering remains unsupported:
this study does not convert scalar integer multiplication into SDOT.

## Proof and correctness gates

`src/Lib.antt` checks the exact guards for live products, MADD/MSUB
successor operands, overwrite before reuse, return register, wrong
subtraction, duplicate addend, mixed width, branch/callee-saved refusal,
source signed-result refusal, exact late and balanced schedules, repeated
x0, mismatched ABI move and clobbered source argument. Mutants deliberately
remove four guards and are rejected by the checker (`mutants.py`).
The final generated `.o` must independently prove the source MIR semantics
against the generated Mach-O, preserving the existing reference
frontend boundary; the policy does not insert a new trusted axiom or
allow an unproved candidate. Existing terminal-only
MADD recognition stays a separate rule with its prior tests intact. The
old MADD guard project checked 18/0/0; the final new guard project
43/0/0, cold Apple library 131/0/0, and the low-mask edge/control
executable matched 917,504 cases. Both final rebuilt ordinary and
latency-policy dot objects are exactly byte-identical to their measured
objects. The reordered-input fallback also rebuilt byte-identically.
The optional algebraic rewrite facts are supplied only where the exact
full four-product shape is recognized. This does not prove the optimizer
for arbitrary programs independently of binary verification.

`run.sh BASE PASS2` expects two isolated exact-base trees, one unchanged
and one with the saved patch decoded and applied. It builds the exact
baseline, final default, historical balanced and final opt-in objects,
checks signatures, repeats both benchmark rotations, cold-checks the
library and guard project, rejects four mutants and builds the reordered-
input balanced fallback source (`other.rt`). No policy or proof gate is
bypassed. Historical earlier rotations are retained as `pass1.csv`,
`pass2.csv` and `schedule-diagnostic.csv`; final table uses the matched
eight-arm runs only. Arm order is base, chain, balanced, late, normal Rust,
balanced Rust, late parallel Rust, late serial Rust for the final files.
