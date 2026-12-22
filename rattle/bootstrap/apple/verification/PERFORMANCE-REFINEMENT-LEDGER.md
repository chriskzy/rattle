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
| 4. Pass3 | Original 1000-loop MIR verified against 2-instruction affine machine bytes; ~503× faster than actual retained loop, ~0.5% slower than Rust (noise) | Opt-in compiler exact-MIR fallback verified; not general affine recognition |

Raw study directories in this branch:
[constant div32](constant-div32-study/README.md),
[MADD](madd-fusion-study/README.md),
[range](range-specialization-study/README.md),
[Lean algebra](lean-arithmetic-study/README.md).
Loop third-pass exact-MIR fallback and certificate are integrated; source and byte mutations refuse, default stays unchanged. The 12-row investigation is scoped to these trials;
not 12 proven optimizations nor full production compiler feature parity.

Integrated final source path includes range specialization, immediate/reciprocal policy, MADD/MSUB fusion, last ALU retarget. Matched integrated range rotation: affine 3.0942→2.8386ms vs Rust2.8389; narrowed3.0906→2.3213 vs Rust2.3211; widened2.8338→2.5814 vs Rust2.5823; widened_sub2.8327→2.5705 vs Rust2.5817. Independent throughput mostly unchanged. All six fixtures 1,311,325 oracle comparisons per mode, 7,867,950 per full mode. Generic reciprocal leaf and composed default/latency artifacts byte-identical to isolated measured objects. See `range-specialization-study/integrated-*.csv`; these are exact combined generated objects, not additive estimates.

## 21:09 UTC native benchmark checkpoint
The user's by-midnight 20–30% superiority target applies to **matched Rust
workloads**, not selected instruction counts. Report the gap even if unmet.
The first four lanes above remain measured and scoped; no percentages add.

| Workload | Prior Rattled | Current candidate | Control and qualification |
|---|---:|---:|---|
| raw source loop, CPU | 81.59 ms | 59.10 ms | −27.62% paired; default integrated, exact bytes |
| identity source loop, CPU | 130.76 ms | 106.01 ms | −18.70% paired; default integrated, exact bytes |
| packed source loop, CPU | 165.18 ms | 136.45 ms | −17.44% paired; default integrated, exact bytes |
| historic scalar source loop, CPU | 105.23 ms | 78.79 ms | comparable Rust ~3.03 ms; still ~26× slower |
| literal u32 left shift dependency | 2.045 ns | 1.792 ns | Rust 1.795; default exact instruction parity |
| literal u32 low mask dependency | 2.098 ns | 1.803 ns | Rust 1.797; default exact instruction parity |
| experimental FP32 common-base two-FMA independent | 1.029 ns | 0.772 ns | Rust 0.772; proof-backed block, source selection disabled |
| experimental FP64 common-base two-FMA independent | 1.029 ns | 0.772 ns | Rust 0.772; proof-backed block, source selection disabled |
| small complete compile (warm cache) | 145.32 s cold | 76.30 s warm | 1.90× faster than cold, same executable; not Rust comparison |

For the three current generated source fixtures, the exact final integrated
compiler also recompiled and executed all three, producing byte-identical
signed binaries to the measured pair candidates. FMA source regression
passed separately. See [paired frame results](frame-recursive-study/README.md),
[literal shifts](literal-shift-study/README.md),
[low masks](low-mask-study/README.md), and the explicitly experimental
[FP chain](../../../reference/stage0/tests/macos-fma-chain-candidate/README.md).
No whole compiler 20–30% superiority claim. More aggressive source
register facts, stack load elimination, typed vector operations and
mathematical alternatives remain the highest priorities.

## 21:24 UTC checkpoint: periodic scalar logical masks

The opt-in Morton interleaving leaf now emits 16 rather than 43 ARM64
instructions. Independent time 1.7742→1.3870 ns/call (21.8% lower time,
27.9% higher throughput), dependent time 6.9695→6.5939 ns/call (5.4%
lower). Rust packed 1.2920 ns, explicit PMULL 1.1150 ns, so strongest Rust
still leads; no claim of parity. Rejected 14-instruction candidate kept
only as negative evidence because a prior low-mask proof failed. Default
control bytes were identical in the isolated comparison. Root integrated
Morton and logic objects exactly match measured SHA-256, with both exact
proofs 3/0/0, independent decoder/guard 14/0/0 and 1,441,792 native logic
checks. See [periodic logical masks](periodic-logic-study/README.md).

## 21:30 UTC checkpoint: actual owned file-read scratch

A bounded positive caller-owned scratch array replaces a new anonymous
snapshot for each exact read. Same 16,384 × 256-byte reads (4 MiB), data
and sample checksum 2,088,960. 25 randomized paired native rounds, median
CPU 54.667→7.733ms (85.85% less time / 7.07× throughput) and wall
55.253→7.814ms. Strong optimized Rust `read_exact_at` 5.232ms CPU;
Rattled still 47.8% more CPU, wins 0/25 against Rust. Current integrated
signed benchmark SHA exactly equals measured binary 5df5d0ea…; native
copy/scratch/Rust all verified checksum and directory cleanup. Separate
boundary model 26/0/0, four rejected mutants, linked image 9/0/0 and zero
skips/stubs. Stage0's unproved source contracts remain explicit; this is
not zero-copy or a general native FFI proof. See [scratch read study](../../reference/stage0/tests/macos-frozen-scratch-bench/README.md).

Gray inverse independently verified and pushed: dependent 4.1229→3.8685ns,
optimized Rust 3.8688ns; independent best Rust PMULL 1.0682ns vs Rattled
1.1276ns. This is scoped source latency parity, not broad superiority.
The experimental FMA source promotion proves actual whole-body derivation
and current Darwin fcntl footprint equivalence (cold 12/0/0), but is
not wired into default and has no measured speed gain yet.

## 21:36 UTC checkpoint: source dot schedule and bounded Adler

Scalar wrapping dot4 source u32/u64: three refinements, default 7→5
instructions; opt-in late multiply-add schedule reduces dependent time
1.585–1.587→1.069–1.0715ns (32.5–32.6%, roughly 48% greater call rate).
Unchanged native Rust -O3 1.586–1.589ns also loses to this schedule;
explicit strongest scheduled Rust 1.0687–1.0723ns is parity, not beaten.
Independent throughput neutral. Two 36-round eight-arm matched rotations,
6.4M arithmetic oracle comparisons, four guard mutants detected. Current
root ordinary/opt-in exact dot objects match measured bytes (SHA prefix
72c0e2a8… / f91c6b13…); exact source proof3/0/0 each, cold guard43/0/0.
Root earlier Gray and Morton opt-in objects also byte-identical after
integration. No broad signed-int8 SDOT source support.

Representative Adler-32 source with proven 5552-byte bound and same
1.421M-byte input/checksum: bounded modulo deferral 84.00→46.11ms,
repeat84.711→46.754ms (45.1%/44.8% less elapsed including launch),
optimized Rust4.375/4.581ms, still 10.54×/10.21× faster. Four-way unrolling
and weighted folding regressed under the Rattled source compiler. Both
native and Lean proof of limit and grouped arithmetic are retained; real
register-residency compiler optimization remains the next blocking step.
See [dot scheduling](madd-chain-study/README.md) and [Adler batching](adler-block-study/README.md).

## 21:40 UTC checkpoint: reusable owned file tile refinements

Fresh randomized 25 matched five-way CPU medians (ms): allocating
snapshot54.810, original scratch7.601, direct first read7.139, prevalidated
owned tile6.118, strongest optimized Rust5.024. Tile 19.5% less CPU than
original scratch, 14.3% less than direct first read, 24/25 wins each; still
21.8% more CPU than Rust (0/25). Median wall results include contention.
Independent root exact tile signed SHA0968e6f7… matches measured binary,
image9/0/0, zero skips/stubs, native checksum2,088,960 with empty scratch
dir. Separate boundary model35/0/0 and five deliberate mutants rejected;
actual separate native partial-page source test preserved. No zero-copy,
source borrow verification or general FFI claim. Split-hot/cold variant
rejected after 40-round repeat (5.8575→5.8865ms CPU, +0.5%).
See [refinements and raw controls](../../reference/stage0/tests/macos-frozen-scratch-bench/README.md).

## 21:48 UTC checkpoint: source MIR succession (offline proof study)

Exact source FMA fixture, same native compiler and 524,288 fused results
plus alias controls. Independently certified MIR transformations preserve
actual source safety, then compile a checked signed image; production
compiler does not yet select these transformations. Two independent
30-run rotations, each six warmups, median wall milliseconds:

| Arm | Round 1 | Round 2 |
|---|---:|---:|
| Current baseline | 22.876 | 22.939 |
| Promote all 68 private homes | 21.902 | 21.954 |
| Join 63 single-use assignments | 19.935 | 20.137 |
| Propagate and sweep 48 copies | 18.139 | 18.426 |
| Compact live-home numbering | 18.052 | 18.246 |
| Matched optimized Rust | 3.220 | 3.361 |

21.1%/20.5% lower wall time vs original Rattled source, still 5.61×/5.43×
slower than Rust. MIR assignments372→261, 126 absent locals removed;
static nonpadding instructions2392→2019, LDR800→552 and STR593→495,
all eight strict FMADD preserved. Current root cold proof modules
4/4/8/3/7/6 all zero holes/rejections; independent native reruns of
all five signed images and Rust exit37, original hashes and cold image
9/0/0 each, no stubs. See [exact study](optimization-trials/fma-storage-promotion/README.md).

Separately, the actual fetched-machine Adler counted recurrence proves
5 instructions per positive iteration, complete memory unchanged under
immutable fetch, arbitrary u32 state and positive count; current cold
72/0/0. Source/MIR and generic selection not yet integrated. The guarded
relative `_pread` GOT emitter was rejected by 50 fresh paired native
runs (5.933→5.945ms CPU, 23/50 wins, Rust4.914ms), no runtime change.

## 22:07 UTC checkpoint: default scoped immutable pointer forwarding

Actual source compiler now uses proved fixed-frame storage-pointer address
selection and exact scoped immutable pointer aliases through stable
prefixes, with effect/overlap/rebinding/cutoff refusal. Two independent
randomized 30-pair timings across six same-source native programs:
raw −3.52/−3.51%, identity −5.31/−5.18%, packed cast −2.22/−2.34%, scalar
−5.12/−5.41%, eight scalar cast forms −6.63/−8.13%, strict FMA
−10.09/−9.62% median paired CPU (negative is less time). Every one of the
360 CPU and 360 wall pairs improved, all bootstrapped median intervals
excluded zero. Exact final integrated current head 5153f17f rebuilt all
six signed images, **all byte-identical to the measured candidates**;
root cold Control79/0/0, all final images9/0/0, no skips/stubs, exit37.
Broader multiple-home and branch candidates not enabled. Still no whole
compiler parity claim; strongest Rust remains faster on complete source
workloads. See [matched evidence](frame-alias-current-study/README.md).

## 22:11 UTC checkpoint: verified source-selected grouped Adler kernel

Exact opt-in source `adler_block(state,a,b,remaining)` has a concrete
Mac relocatable object path guarded by the original frontend's complete
MIR equality and existing Mach-O verifier. At 5,552 iterations the
verified four-step grouped path changes 5795.94→1853.63ns (68% less time,
3.13× throughput), vs unchanged Rust scalar5784.27 and equivalent grouped
Rust1831.73ns (Rust 1.2% lower time). 1,075,936 independent matched checks
on exact measured bytes and independently repeated on root rebuilt
object SHA93bd48b7…: all matched, including remainder, zero and wrapping.
Root actual source lowering entry151, exact independent function and whole
MIR check; Match2/Mir48/Small67/Direct3/ABI29/GroupMath20/GroupMachine163/
GroupDirect3/Object2 all admitted without holes or rejections. Default path
unchanged, only explicit study opt-in after original compiler refusal.
This is a kernel, not the complete Adler program. **New stronger** equivalent
Rust delayed-lane experiment (~297ns at width40) is much faster still;
not at overall strongest parity. Work on exact SIMD lane algebra/codegen
continues. See [source and machine study](adler-mir-study/README.md).

## 22:33 UTC overnight gap-first checkpoint (through 08:00)

Owner priority: close gaps against strongest optimized Rust and the native
x86-64 Rattle capability set first, then rank ten further gain routes using the
original 60% potential / 40% engineering feasibility rubric. No result is a
global parity claim. Exact current draft head before this ledger is `7d0a3f589`.
Current strongly controlled source workloads outrank isolated leaf wins:

| Gap | Current evidence | Next acceptance test |
|---|---|---|
| Stack traffic / frozen scalar FP | Native pointer forwarding is repeatably faster; generic offline MIR sequence improves full FP while best Rust still leads by >4× | Actual source-selected scalar promotion, proved local lifetime/non-escape, loop live-in/out and backedge, compare bit-exact strict FMA/casts and full Rust |
| Packed arithmetic / buffers | Verified i32/u32 packed casts and exact packed reduction/assembly studies do not imply whole-loop parity | Reuse architecture-neutral `Promote`; vector region fusion and no observable intermediate copy, scalar tail and alias rejection, compare vectorized Rust |
| Integer shifted operands | Strict object guarded immediates/div by const and periodic masks exist; nested Stage0 shift + ADD/SUB often uses separate instructions | Generalized shifted-register operand path with exact width, guards, overflow/flags, whole source A/B and optimized Rust |
| Adler delayed lanes | Exact opt-in mode3 source-selected four-lane object, 1731.94 ns at count5552 vs prior grouped1851.37; Rust width4 1293.51, strongest width40 299.00 | Exact full-model wide schedule, compare strongest Rust40 at5552 and65535, test tails and preserved ABI |
| Cached read/allocator | Current signed arena CPU6.783→1.933ms for 4MiB logical vs Rust scratch4.628/arena0.144; native preadv CPU14.498→10.249 vs Rust6.076; owning pair plan CPU10.126→8.877 vs matched Rust5.889 | Reduce verified hot descriptor and allocation/stack copies, same bytes and same syscalls, strongest equally batched Rust; no physical storage claim |
| Full x86-64 Linux feature gaps | Native self-hosted O3, complete std/contracts/threads and general FFI/mmap not ported | Follow `lean-arithmetic-study/PORT-MATRIX.md`, real native source and verified ARM lowering, no target-string shortcut |

The original four approaches remain scoped: reciprocal division improved dependent
latency 31–34% with independent throughput tradeoffs and a selective path;
integer fusion ~8% on the tested affine path; range narrowing ~25% on its
matched scalar case; verified fixed-iteration closed form ~503x vs retained
Rattled loop, matched Rust closed form. These are not full compiler passes.
New #5–7 overnight lanes explicitly target NEON operation/temporary fusion,
full-loop register/constant residency and independent scheduling, and exact
shifted operand/shift-add/mask folding. Consult primary design references
[LLVM loop and SLP vectorization](https://llvm.org/docs/Vectorizers.html) for
cost model, dependency and tail handling; [Apple Accelerate](https://developer.apple.com/accelerate/)
for a separate native array/linear algebra control where contracts permit. A
fused vector operation requires exact semantic/rounding equivalence or an
explicit separately qualified numerical tolerance; not proof by library call.
No ranking of the additional ten is represented as completed while these gaps
remain. For every returned result, compare its actual strongest matched control,
preserve failures, then select the next gap or smaller proof-directed remedy.
