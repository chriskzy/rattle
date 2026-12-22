# FMA source temporary: proved normalization study (not Stage0-integrated)

The ordinary Stage0 .rt front end currently lowers even consecutive explicit
fused operations to a forest of storage lifetimes. In the chain smoke, the
first FP32 expression is approximately:

- allocate result homes 32 and 31;
- allocate argument homes 26, 24, and 22;
- load three values from earlier local storage, store them to argument homes;
- load each argument home into locals 27, 28, 29;
- assign local 30 with strict mul_add on those locals;
- leave the three argument lifetimes, store the fused result into home 31;
- nested block loads home 31, stores into home 32, and exits;
- repeat for second FMA with homes 45, 44, 39, 37, 35 and local 43.

Consequently the strict FMA instructions are not adjacent MIR assignments.
The verified two-MIR compact selector does **not** fire on this source.

src/Lib.antt uses the existing architecture-independent optimizer's
IsPromotion / Promotes and Pass contracts with apple_arm64 declarations.
It certifies the restricted inner source shape "with_storage p {store p input;
load temp p; fused(temp, other, third)}" for both IEEE formats. The old loads
and stores become ordinary local-to-local assignments to fresh typed
locals. The strict fused operation and its fault semantics remain unchanged.
The storage scope remains, retaining address/lifetime semantics. The
pointer-escape negative proves such a reference cannot be treated as an
unrelated leaf. No new axiom, checker flag, or proof bypass is introduced.

Cold AnTT: 16 declarations, 0 rejected, 0 holes. This is a certificate for
the narrow source subshape, not an automatic rewrite or native speed claim.
It deliberately reuses the existing theorem promotion_hides rather than
inventing a second proof of private memory behavior. The checked pass
contract is architecture-neutral; the whole-program theorem requires
confined calls, argument preservation, and storage bounds from the
existing optimizer.

Next development:
1. Use the already checked promotion planner on all non-escaping argument and
   result homes of the observed wrapper; preserve shape and pointer checks.
2. Apply the checked copy-propagation and control-rearrangement passes to
   remove redundant local moves and nested control. Preserve undefined
   reads and both explicit fused-operation fault boundaries.
3. Connect the optimized function's certified Derived / Pass relation
   to Stage0's actual Activation and linked-image proof. The current
   Stage0 theorem certifies the supplied MIR directly, not a transformed
   relation. Do not silently substitute promoted bodies before proving this
   bridge.
4. Re-run both original signed source and independently evaluated typed MIR,
   inspect actual compact FMADD instructions, and measure the exact workload
   versus the old compiler and Rust. No source gain is established until
   step 4.

## Exact source fixture, first argument group

The generated whole-function certificate is bound to the original emitted
Mir125 SHA256 6f2fe10ebffc10d9435c0213fafa8f72af41d318b3c37a6ac5ff0b9307c6e93b.
It covers the three private FP32 homes 22,24,26 in the actual 490-local
source function, not merely an invented subexpression. The declaration
context, source function identity and derived-function witness are checked
against the original bootstrap Whole. The separate bridge templates prove
the optimizer's composition with actual Darwin call semantics, including
renumbering of all syscall pointer footprints. An independent bridge also
proves generic and Darwin source safety equivalent for their launch inputs;
Darwin safety of the optimized source follows for arbitrary launch configs.
This does not equate the platforms' different resource ledgers.

The offline transformed-MIR image was linked with no uncompiled functions:
cold bridge 17/0/0, Darwin safety transfer 3/0/0, image 9/0/0. Native signature
and exit37 passed, including 524288 fused operation results plus alias
controls. Image SHA256 dc6b835cbe9cc864ea9a4f3ff140aafabcc2fdf19805d3c51e9fe86b3c7785bf.
Both baseline and promoted image have 4099 disassembly lines; first
argument group is outside the timed hot loops. No speed claim.

For comparison the existing typed-MIR pair selector failed to change the
ordinary source image at all: baseline and selector both SHA256
04a568ebfd82bcdd77637b31d955aa721b4c9a87e1826e03a0dac44b1c78d756.
18 rotating launch-inclusive median timings: baseline 30.246250ms, selector
30.313688ms, matched Rust 3.331167ms (~9.1x slower). The compact typed pair
is proven but does not fire on that source. Neither experiment changes
default compiler source output.

## Hot-loop argument homes

A second certificate promotes 12 private FP32/64 argument homes in both hot
loop pairs. The exact raw source is unchanged; the proof generator admits
only recognized source memory operations and checks all other uses with
the existing is_unrelated witness. The offline source safety transfer was
cold 3/0/0 (including the checked 12-home layout and complete body pass);
native linked image 9/0/0, no uncompiled functions, valid ad-hoc signature,
exit37, all original source numerical and alias checks. Image SHA256
270ed7df4c7ebe1b82bf613a18cfacf2aec210893c6ba9daecd59c642a4be83c.

The generated Mach-O has 24 fewer LDR instructions, replaced by alignment
padding; eight explicit FMADD remain and no compact source pair fires.
21 rotating launch-inclusive samples in hot-timings.json:
baseline 31.518833ms, promoted 31.525208ms, matched Rust 3.453292ms.
This is **no measured speedup**, and still 9.13x slower than Rust. The
study is not a production optimizer default. It motivates the more
substantial copy propagation and register allocation steps.

## All 68 FP homes and 63 single-use assignment joins (pending native A/B)

The third variant uses the same raw source snapshot and extends the
promotion to all 68 observed scalar FP32/FP64 private scopes, including
result homes. The complete actual body certificate and typed fresh-home
layout checked (4 and 15 declarations, zero rejection or holes), and its
actual whole-program Darwin source safety bridge checked cold (3/0/0) on
the newer fcntl-guarded syscall model.

The fourth variant reuses the architecture-neutral Copying.join_assignment
proof: if a temporary has precisely one read, immediately after its
assignment, the original expression can be evaluated directly into that
copy's destination. This preserves evaluation and fault behavior including
loads, without claiming they are pure. There are 63 exact joins in the
promoted source. All names that are read again are checked via SameOperand;
a dead name cannot satisfy that witness. The full CopiesAt certificate is
8/0/0, and the combined actual source Darwin safety transfer is 3/0/0,
with imports drawn from the native proof cache. The final combined whole-
program bridge was also checked cold (20/0/0), and arbitrary Darwin source
safety transfer checked cold (3/0/0; 10,142 kernel items). Matched native
timing has not yet been executed under current machine load. This does not change the compiler default or establish any
speed improvement.

Generate the certificates from a preserved raw source MIR using
generate_actual.py, generate_hot.py, generate_all.py and generate_join.py.
The first three pin the exact raw source SHA; the fourth reads the certified
all-home body. replay.sh creates a new isolated WORK directory, checks
the source fingerprint, verifies the actual source bridge cold before
substituting a certified transformed body, invokes the standard assembler
with its independent cold image verification, requires no stubs and the
native signed source test's exit37, and exports its disassembly. Never use
the transformed MIR as a production compiler default without the full
compiler-selection proof and independent evaluation.

## Further source copy propagation, dead-copy sweep, and live-home compaction

The fifth variant propagates the operand-equality facts across all eight
actual strict fused operations. The exact whole-body checked pass rewrites
24 intermediate copies, and each of the mathematical operations' 24
operands to the original live source value. Its proof uses the existing
Propagated and Assigned witnesses and preserves evaluation and fault edges.
A subsequent checked CopiesAt sweep removes the 48 now-unread copy
assignments. The actual promoted body had 372 assignments, the joined
body 309, and the swept body 261. All eight fused instructions remain
strict; no reassociation, contraction or fast-math.

A sixth variant removes 126 absent local homes by an injective type-
preserving remapping of every read, assignment target and storage binding.
The promoted 558 local types become 432, compared with 490 in the original.
Layout and renaming proof 45/0/0, source copy witness 6/0/0; the complete
actual Darwin source safety transfer checked cold 3/0/0 (10,212 kernel
items). The individual propagation and sweep certificates checked 3/0/0
and 7/0/0. All 171 with_storage scopes remain, including their allocation
and free semantics; this is not an unsound liveness omission of pointer
writes. Native A/B timing is pending.

Native newer-backend baseline/all/joined images each independently cold
checked 9/0/0, no stubs, native signature verification and exit37.
SHA256 baseline 6910f1a11913552082c5b4137175d5313dcc139e34373cb5b71133f5c65a869f;
all 68 homes d64706b7d888e3c445951acc9f39b8e331b0e231b0982ac729a7ea3c7e238207;
joined 453738f451f41b840ebbc1ba94c689f66a585f4c1e468a956f5f326110731b63.
The same newer backend emits 2392 non-padding section instructions for
baseline, 2423 for all homes (larger frame introduces address materialization),
2295 for joined. This is a static difference, not measured runtime.

The extra reproducible certificate generators consume the preceding
checked source body, and the final actual source bridge proves the complete
sequence of promotions, copy joins, propagation, dead-copy sweep and
compact renaming. Replay the swept or compact variant in independent
fresh WORK directories using the same source, checker and backend.

## Final matched native source results

All five independent fresh images (identical newer backend, exact original
source fixture, controlled MIR transformation) passed the ordinary cold
linked-image gate 9/0/0, no stubs, valid native signatures and exit37.
All source assertions include 524,288 individual strict fused-operation
results and alias cases. Swept SHA256
e9a4e7791dff9d24fab908e6de52e6b2ee3e994f6ac1a59258000d3ccf823645;
compact SHA256
f9404dee30105b575ba0e85c3f2cf4118637d4bf06ff5fd4c27dc8772932acab.
The exact linked backend base is 326a5c93a601dc4041a5b22f0598afbb77e9a60b
with the guarded-Darwin proof and isolated study-only commits; no compiler
production code change between these five arms.

Two independent balanced rotating six-arm orders, 36 rounds each,
discarding six warm-up rounds and retaining 30 measurements per arm.
Launch-inclusive wall-clock medians in milliseconds, on the same Mac:

| source image | rotation 1 | rotation 2 | nonpadding text instructions |
|---|---:|---:|---:|
| baseline | 22.8760 | 22.9392 | 2392 |
| all 68 promoted homes | 21.9024 | 21.9541 | 2423 |
| 63 assignment joins | 19.9351 | 20.1366 | 2295 |
| propagation and dead-copy sweep | 18.1388 | 18.4265 | 2199 |
| compact 432-live-home renaming | 18.0518 | 18.2464 | 2019 |
| matched optimised Rust | 3.2200 | 3.3613 | not compared |

End-to-end compact improvement: 1.267x and 1.257x speedup (21.1% and
20.5% less elapsed wall time), with 15.6% fewer nonpadding static text
instructions, 31.0% fewer LDR and 16.5% fewer STR. All eight strict
FMADD remain. Compact remains 5.61x and 5.43x slower than matched Rust;
this is meaningful actual source progress, not native Rust parity.
Complete per-run samples and mnemonic counts are in final-timings.json.
The earlier independent preliminary rotation is also retained.

These results apply only to the exact generated source fixture. The
offline checked rewrite is not a compiler default or a generic selector.
No change to allocation/free semantics, FP rounding, NaN handling or
sticky exception behavior is implied.

## Automatic closed-source qualification

discover_generic.py now discovers eligible private scalar FP homes
automatically from the actual generated typed MIR, with no fixed source
hash, local count, pointer IDs or function ID. It admits only closed
parameterless function bodies composed of supported structural statements.
Every promoted pointer must have one lexical storage binding, a matching
non-null pointer type, direct typed load/store accesses in its scope, and
no overwritten binding or escape. Unsupported bodies or no candidate
return a refusal/fallback without a generated transformation. The
generated layout, source pass, exact original function identity and
whole-program Darwin safety bridge remain independent AnTT gates.

discover_pipeline_generic.py extends a fresh candidate with automatically
generated copy joins, FMA operand propagation, dead-copy sweep and
injective live-home compaction. It never alters the primary candidate.
Its optional full pipeline reproduces the measured FMA compact body
exactly (SHA256 db348c879c358c43d82e1346ac432d82fa5db1eb28be4fe9b0bc5ddff43b15d2).
On independent actual Stage0 FP narrowing and sqrt sources, the full
automatic candidate discovers 88/104 private homes, joins 113/131
single-use copies, and compacts 861→717 / 966→800 homes. All three
complete actual-source Darwin safety transfer certificates passed cold
3/0/0 (10,175 / 10,198 / 10,206 kernel items). These are not claims
about arbitrary source functions, or production compiler defaults.

Qualification controls in test_discover_generic.py reject escapes,
out-of-scope reads, duplicate bindings, overwritten pointers, unsupported
control and absent candidates. A stronger negative modified a constant
in a detected candidate's original typed source; the actual-source
identity proof rejected the mismatch 1065353217 versus 1065353216.
No transformed native image was built for that mutant.

replay_generic.sh accepts a preserved generated WORK/macos directory
and a closed function ID (or main, resolved from the generated Whole).
It can replay baseline, automatic promotion, or the optional auto-full
pipeline in a new isolated output folder, requiring cold actual source
safety and native linked-image proof gates before any candidate is
executed. For this source test qualification an expected exit code is
required (default37). This is an offline optional optimizer replay, not
a production compiler selection or an independent proof of Stage0's
unproved high-level source-to-MIR translation.

### Independent native qualification

Two rotating 24-measured-sample arms per workload, same M4 host, same
backend and original generated Stage0 source; all selected candidates
passed the cold whole-program Darwin safety transfer (3/0/0) and linked
image (9/0/0), no stubs, signed actual native executable exit37.

| source | baseline medians ms | automatic full medians ms | matched Rust medians ms | nonpadding text |
|---|---:|---:|---:|---:|
| strict F64→F32 narrowing | 10.582 / 10.759 | 9.965 / 9.847 | 3.388 / 3.366 | 3838→3385 |
| strict F32/64 sqrt | 10.277 / 10.384 | 9.697 / 9.602 | 3.637 / 3.756 | 4297→3740 |

Narrowing wall time reduced 5.8% / 8.5%, sqrt 5.6% / 7.5%.
The independent narrowing promotion-only variant measured 10.383 /
10.295 ms. Matched Rust remains faster, and these are launch-inclusive
elapsed times rather than isolated operation latencies. FCVT22 and
FSQRT26 instruction counts are unchanged; fewer memory operations and
home materializations drive these improvements. Full raw timing samples
and mnemonic counts are retained in generic-*-timings.json.

SHA256 of linked baseline and full candidates respectively:
narrowing d2d22de50a56d07bfc69807cf9704f01b7518ffad37bcc36ed1c9770ad4bd4c6
and 143d768c140b1ea8ac521c237d45b6277cd19ae02a954e13845b986285bac663;
sqrt d802bf1ed0df6a54be6060653289193ef6d648697b55b0196e1781eceb4b3bfb
and a6484aaedcc48578ea9eb259608201efb628807e0f9cb8bff69b5917b99386b4.

### Broader scalar propagation (opt-in)

The explicit auto-scalar replay allows the same typed, stable-fact
proof to propagate operands of strict scalar unary, binary and rounded
casts, not just FMA. It removes 44 more narrow / 52 more sqrt copy
assignments (717→673 / 800→748 homes); the original FMA compact body
is unchanged. Independent actual source/whole-program safety passed
cold3/0/0 (10197 and 10203 kernel items). Both new linked native images
passed cold9/0/0, zero stubs, codesign verification and exit37.

Two more balanced four-arm 24-measured-round rotations:

| source | baseline ms | full-auto ms | scalar-auto ms | matched Rust ms |
|---|---:|---:|---:|---:|
| narrowing | 10.687 / 10.753 | 10.137 / 9.994 | 9.794 / 9.728 | 3.639 / 3.555 |
| sqrt | 10.968 / 10.327 | 10.350 / 9.732 | 9.926 / 9.495 | 4.321 / 3.779 |

The additional option reduces wall time by 3.4% / 2.7% (narrow)
and 4.1% / 2.4% (sqrt) compared to the original full-auto replay.
Compared to unoptimized baseline, reductions are 8.4% / 9.5% and
9.5% / 8.1%. Nonpadding text now 3304 / 3642 instructions, unchanged
22 FCVT / 26 FSQRT, fewer LDR and STR. All timed calls exited37.
Matched Rust remains faster (2.69x–2.74x narrow; 2.30x–2.51x sqrt).
Results are launch-inclusive, not isolated instruction timings.
Raw samples and mnemonic counts: generic-*-scalar-timings.json.

Exact new image SHA256:
narrow 9d12cba20fda0d79b8057f4a604e98ea5ae3c7606f94c9e86684932774cd3c33;
sqrt f862d77546e1d11d23e3e380299c818202a8746b4ef40ff3144220a972e375ff.
This remains a replay option; no generic/default compiler promotion.

## Separate projected-dead-home proof (not compiler-selected)

The next native barrier is the 171 retained with_storage lifetimes and
their machine pointer-home writes. Removing the storage event would be
unsound. The new DeadProjection study preserves allocation, original
typed binding checks (and faults), and free action while projecting only
one unread local out of Ready. Source operand, binary, fused, load,
store, write and straight-body projection proofs are exact. Continuations
must satisfy an explicit projection-respect condition; this is not inferred
from a local observation alone.

The isolated Storage proof-tail theorem begin_dead reuses the existing
native allocation proof at the same PC, with no pointer-home store and
unchanged live-byte/stack/register readiness. Its actual machine proof
checked cold 4/0/0 (12,322 kernel items, including the existing three
Storage proof declarations); exact ReadyDead binding transport checked
cold 2/0/0 (9,555 kernel items). The source projection module has 23
admitted declarations without holes. Eight extracted real compact source
FMA inner scopes satisfy NoDeadStraight (cold 8/0/0), but these are only
body witnesses; full continuation liveness and actual backend selection
remain outstanding. A mutant attempting to omit an actually read local
is rejected, rather than treating its value as unconstrained.

check_dead_storage.py reconstructs an independent proof project by
appending only the new theorem to the exact existing Storage proof
(pinned backend source SHA), then checks projected storage and Ready
cold and an expected-negative read control. It does not compile an
experimental native executable or change any production compiler code.

### Full structured dead-home projection and actual Control seam

The separate checked liveness proof now covers all actual supported
structured statements and arbitrary guarded loop unfoldings. The
original typed allocation, binding check, pointer ownership, free and
fault actions remain exact; only native pointer-home bytes may be
omitted when the original value is never read. forget_ready projects
the real Ready record without weakening any live-value, register, frame
or memory invariant.

The exact compact typed MIR scan identifies 68 globally unread storage
bindings. generate_dead_whole.py generates whole-body structural
certificates; all 68 have passed cold (68/0/0). A negative proof for
actually read local 388 is rejected by not (eqb 388 388) versus true.
This is a proof about the exact source continuation, including its
loops and branches, rather than an observation of the hot FMA pair.

begin_dead_whole reuses actual machine allocation and storage proof
at the same PC, taking a full body projection rather than only a
straight body. Cold4/0/0 (12,332 kernel items). The actual compiler
storage_runs_dead_explicit proves that the retained compiled nested
body can begin directly at that PC, using exact existing Continues,
Matches, leaving_storage and code positions. Cold77/0/0 for the copied
Control module (14,521 kernel items). The actual TailIndependent
predicate covers more-body, branch jump, block, guarded loop re-entry,
storage-free and final continuation; tail_respects and
storage_runs_dead_from_tail discharge the explicit semantic premise
from a certified actual continuation instead of assuming it.

check_dead_whole.py rebuilds a separate proof project from the pinned
Storage and Control source and the new proof tails. It does not modify
the original compiler. It checks cold all actual 68, Storage, Ready and
Control, and refuses the actual live-read negative mutation. The
production compiler is unchanged: global selection and altered code
position metadata still need end-to-end proof, native source replay and
benchmark qualification. These theorem receipts make no speed claim.

The final copied Control proof, including the real Tail adapter, passed
cold82/0/0 (14,531 kernel items). The complete 68-source candidate cold
gate admitted 68/0/0 (1,537 kernel items). No proof limits were changed.

#### Current frame/alias backend requalification

Rebased the proof study on exact c99c3e99c6f1a20ff83e9650bdbff8598171ad03.
The existing storage_found result carries alias shape metadata and the
frame-aware command encoder. The selected dead route explicitly retains
ordinary nested body compilation; it never assumes the omitted pointer
home still exists for alias forwarding. Updated pinned source hashes.
Fresh portable replay: actual source68/0/0 cold (1,537 kernel items),
Storage4/0/0 cold (12,409), Ready3/0/0 cold (9,637), Control85/0/0 cold
(14,625). The active-read negative remains rejected. Previous 82-count
receipt refers to the earlier Control module; current three new original
alias declarations account for the count change, not proof weakening.

### Actual verified native dead-storage binding omission

The experimental compiler now selects private dead storage bindings
automatically. The source proof is equality of the entire guarded,
returned computation under the selected mask; storage allocation,
typed binding validation (including faults), exact pointer ownership,
and free actions are retained. It does not merely assert that final
outputs appear equal. The native masked semantics retains ordinary full
Ready/frame invariants; the selected storage skips only the pointer-home
address/store command. Both selected and unselected storage use the same
actual allocation/free proof, and unselected storage still supports
normal frame alias forwarding.

The compiler Plan carries the exact in-language selected list. Unsupported
source control or operands conservatively select no bindings. The actual
compact source selects 68 of 171 storage bindings; 36 are in the tested
131,072-iteration hot loop. The selector rejects the live-read local388.
The verified source mask theorem composes all 68 for the same function,
including arbitrary guarded loop unfoldings and source continuation
semantics. The actual ARM64 Control proof now transports this exact
source equality through entry, loops, calls and native continuation
metadata.

Exact enabled proof-source prototype bb71e42985f175996878ad2b747cd9e1d98a2c98
(on c99c3e99 native backend plus independent source study) passed cold
Control82/0/0 (14,627 kernel items), cold actual source transfer3/0/0
(10,178), cold linked Image9/0/0 (57,271), zero stubs, codesign
verification, and actual signed native source exit37, including the
524,288 strict fused-result checks and alias controls. Exact enabled
image SHA256 db428b9abb2390efd2b44c467fdf7707438799c99aa174dab9e87fbb89d0a217.
Compared to the qualified c99 full automatic promoted source,
main's native code size 5992→5448 bytes, nonpadding instructions
1801→1665, STR495→427, SUB300→232, LDR505 unchanged and eight strict
FMADD unchanged. These are actual native code-generation results, not
a measured elapsed speedup. Paired timing and broader native controls
are outstanding; no Rust parity claim.

The ordinary compiler is explicitly configured OFF in DeadScanGate.antt.
The separate replay_dead_enabled.sh makes a fresh detached worktree
from a clean exact commit, changes only the documented compile-time gate
there, generates mounts, and uses the existing proof-required Stage0
replay to compile the supplied test fixture. It preserves proof receipts
and verifies an explicitly expected native exit; it never edits the
ordinary checkout. This option applies to the Stage0 Apple mini backend,
not the distinct Apple object pipeline or full self-hosted compiler.
The default-off exact image comparison and configured-on reproduction
must pass before the opt-in is considered qualified.

#### Default-off byte identity and paired native measurement

Fresh configured default-off source replay from exact commit
6537eacf2896c24e96c77ccefc1d12ccc2492daf passed Control82/0/0,
actual source transfer3/0/0, cold linked Image9/0/0 (57,271 kernel items),
zero stubs, codesign and native exit37. Its complete Mach-O is byte for
byte identical to the earlier current c99 full automatic promotion
image (SHA256 6e099cc1ff6841b5b8b40e6bd7eb2c9d126cc88165fb1e3db31f71fe272be4b0).
The enabled experimental image is distinct and remains opt-in only.

Randomized complete paired blocks, independent seeds 20261222/20261223,
five warm-up rounds and 35 measured per arm per seed. Monotonic
launch-inclusive wall and child user+system CPU elapsed are both retained.

| source arm | wall ms first / second | CPU ms first / second |
|---|---:|---:|
| c99 baseline (no source promotion) | 21.236 / 21.214 | 19.698 / 19.666 |
| default-off (full prior promotion) | 17.069 / 17.111 | 15.534 / 15.494 |
| enabled dead-binding omission | 16.031 / 16.229 | 14.579 / 14.741 |
| matched optimized Rust | 3.409 / 3.504 | 2.052 / 2.028 |

The new native dead-binding option gives another 6.08% / 5.15% lower
wall time and 6.15% / 4.86% lower child CPU time than the byte-identical
default-off image, while retaining all eight strict FMADD instructions.
Together with existing source promotion, the current baseline gains
24.5% / 23.5% lower wall and 26.0% / 25.0% lower CPU. Every measured
child exited37. The enabled image remains 4.7x / 4.6x slower than
matched Rust wall time; no parity claim. Raw per-run orders, wall/CPU
samples, instruction counts and load snapshots are in
fma-dead-enabled-timings.json. Background low-job proof work may
contribute to wall variation; randomized blocks and matching CPU
improvement provide the more robust comparison. No new proof limits.
#### Interaction with current verified frame alias backend

Fresh baseline and full automatic promoted FMA source on exact c99c3e99
backend (with current frame-aware addressing and pointer alias proof).
Both actual source images passed cold9/0/0, no stubs, signed and exit37;
the full candidate also passed cold actual source transfer 3/0/0. Two
balanced five-arm rotations, 30 measurements per arm each:

| image | median ms first / second | nonpadding instructions |
|---|---:|---:|
| old backend baseline | 23.124 / 23.198 | 2392 |
| old backend full | 18.613 / 18.767 | 2019 |
| current backend baseline | 21.625 / 21.645 | 2150 |
| current backend full | 17.607 / 17.322 | 1801 |
| matched Rust | 3.556 / 3.614 | not compared |

Current backend generic source promotion saves 18.6% / 20.0%
relative to its own new baseline. Combining the two independent
improvements reduces wall time by 23.9% / 25.3% relative to the older
baseline under the same paired rotation; current full remains 4.95x /
4.79x slower than matched Rust. New baseline reads/writes are 729/593,
new full 505/495 (LDR/STR), same eight strict FMA instructions. Full
raw samples and counts: fma-c99-native-timings.json.

New baseline SHA256 ea3c3bdcf565741ae0310d11d0a3b343a0ae26cce49fc702512ca487904d829f;
new full 6e099cc1ff6841b5b8b40e6bd7eb2c9d126cc88165fb1e3db31f71fe272be4b0.
No production automatic promotion or dead-binding omission in this
measurement.

### Configured-on wrapper qualification

The tracked default-off wrapper was replayed from exact commit
`9672d3e46fd89a7885b5fa45fc846745f0c65589`. Its detached shadow changed only
the gate to enabled (SHA256
`80ab5db303a432b99211e001027022d93094f0f529118f951d26518257e5649d`).
Cold source bridge: 3 admitted, 0 rejected, 0 holes. Cold linked image:
9/0/0 (57,271 kernel items), zero stubs, signed executable exit 37.
Image SHA256 `db428b9abb2390efd2b44c467fdf7707438799c99aa174dab9e87fbb89d0a217`
is byte-identical by cmp to the independently built enabled prototype;
the randomized timing receipt therefore covers the exact configured-on
native bytes. Default-off remains unchanged, no compiler-wide speed claim.

### Integrated current Darwin runtime requalification, 22:49 UTC

The initial merged-source replay correctly refused its old Darwin block-ID
assumption on the newer real preadv descriptor footprint. Repaired the
exact mapping lemma for `pair_list`, all four digit fields, and both stored
pointer provenances via `KeepsApart` and existing `digits_stay` /
`read_provenance_moves`. Normal Darwin rows remain unchanged. Current
DarwinBlockIds17/0/0; actual source bridge3/0/0 after repair; full default-off
and configured-on linked signed image proof9/0/0, zero stubs, expected native
exit37. Both full images byte-identical to the independently measured
ones: default-off `6e099cc1ff6841b5b8b40e6bd7eb2c9d126cc88165fb1e3db31f71fe272be4b0`,
configured-on `db428b9abb2390efd2b44c467fdf7707438799c99aa174dab9e87fbb89d0a217`.
The exact guarded wrapper changed only its private checkout's gate; the
tracked gate remains disabled. Earlier paired 5–6% additional CPU/wall
improvement is therefore evidence for these exact bytes. No generic full
O3, source contract, mmap, or Rust parity claim.
### Additional typed scalar-home candidate (unqualified generator)

The new explicit auto-all-storage / auto-all-scalars replay options
extend the finite promoted-storage type choices to fixed U32/U64 in
addition to F32/F64, and optionally extend stable operand substitutions
to ordinary integer arithmetic and typed bit/truncating casts. Neither
operation changes the order of evaluation or invents arithmetic
identities. Default existing FP replay choices are unchanged. Unsupported
types, escaped or overwritten pointers, and mismatched dereferences
remain conservative refusals. Integer detector tests and old controls
pass12/12.

On the preserved actual FMA source, the generator identifies 150 private
candidate storage bindings (82 more integer homes than the existing
68 floating homes), 131 adjacent assignment joins, 50 stable operand
groups, 116 dead-copy eliminations and compacts 640→378 homes. The
generated source candidate has 150 unread storage targets (92 in its
hot loop). These are generator receipts ONLY; the actual typed Layout,
Promotion, whole-program source transfer, signed native image and
runtime regressions must be checked before any semantic or speed claim.

### All-scalar candidate, default-off native proof

The optional `auto-all-scalars` mode selects 150 of 171 storage bindings
from the actual FMA source, vs 68 with FP-only selection. It extends
finite scalar layout to u32/u64, preserving exact bits and typed operands.
Python discovery controls: 12/12. Exact actual source bridge admitted
3 declarations, 0 rejected, 0 holes (10,176 kernel items). A cold linked
source image admitted 9/0/0 (57,269 kernel items), zero stubs, signed
native exit 37. SHA256
`ed97074f96539bb85451ba77d7021131bf58f9bd3ebf97e4909f539f4bdeb69e`.
With the native dead-storage gate still off, disassembly comparison:

| actual native image | nonpadding ops | LDR | STR | SUB | FMADD |
|---|---:|---:|---:|---:|---:|
| original c99 |2150|729|593|314|8|
| FP-only whole optimizer, gate off |1801|505|495|300|8|
| FP-only whole optimizer, gate on |1665|505|427|232|8|
| all-scalar optimizer, gate off |1393|233|359|300|8|

The all-scalar route has 22.7% fewer static nonpadding instructions and
53.9% fewer LDRs than FP-only gate-off source, not a measured speedup.
Configured-on all-scalar proof and timing remain pending; no default
selection or source-wide inference follows from one successful fixture.

### Configured-on all-scalar source qualification and paired timings

The actual `replay_dead_enabled.sh` wrapper on exact committed base
`23dcf0eb55834f2541bafb4a90b1a30e3618f257` generated its independent
configured-on shadow. Cold source bridge: 3/0/0 (10,176 kernel items).
Cold linked image: 9/0/0 (57,269), zero stubs, signed native exit 37.
SHA256 `d370fc4ba6a51efa7dc8f724eb07e1b89786ad9e90f0ec15d89c5304386af216`.
Nonpadding text 1093; LDR 233, STR 209, SUB 150, eight FMADD unchanged.
Compared to the original current c99 baseline, 49.2% fewer static
instructions, and substantially less dynamic frame traffic.

Two randomized balanced 30-block rotations (all five arms exactly once
per block; randomized order balanced across positions; five warmups
each per rotation). Every process returned 37. Native wall includes
launch overhead; CPU is child user+system. Source fixture uses 131,072
loop rounds and 524,288 fused checks, including separate source alias
controls.

| actual native executable | wall ms first / second | child CPU ms first / second |
|---|---:|---:|
| c99 baseline |20.800 / 20.865|19.493 / 19.568|
| automatic FP promotion + dead storage |15.924 / 15.962|14.569 / 14.586|
| automatic all-scalar, native gate off |9.972 / 10.039|8.717 / 8.690|
| automatic all-scalar, native gate on |8.191 / 8.180|6.848 / 6.823|
| strongest matched Rust 1.91.1 |3.201 / 3.269|1.918 / 1.934|

All-scalar gate-on reduces wall 60.6/60.8% vs baseline (2.54/2.55x),
CPU 64.9/65.1%. Against previous FP-on candidate, wall 48.6/48.8% lower.
Against all-scalar gate-off, wall lowers 17.9/18.5%, showing the native
dead-binding proof adds still more value on a broader candidate.
Still 2.56/2.50x slower than strongest matched Rust wall and 3.57/3.53x
CPU; no Rust parity or compiler-wide default promotion claim.
Raw timings (including randomized orders, load, hashes) in
`fma-all-scalar-timings.json`.

### Integrated all-scalar current fork requalification, 23:12 UTC

Replayed actual frozen FMA source through the exact `auto-all-scalars`
mode with the published Darwin provenance repair, integrated Adler mode6,
and no other source changes. Both source-bridge proof runs 3/0/0, both
signed native linked image runs 9/0/0; no stubs, expected exit37. Actual
SHA256 matches the earlier independently timed objects exactly:
default-off `ed97074f96539bb85451ba77d7021131bf58f9bd3ebf97e4909f539f4bdeb69e`,
configured-on `d370fc4ba6a51efa7dc8f724eb07e1b89786ad9e90f0ec15d89c5304386af216`.
The configured-on isolated wrapper changed only its gate; tracked default
remains false. The exact source and object proofs do not relax full source
contract or provide a compiler-wide speed claim.
### Stable literal and structured control-flow propagation (exact actual source)

Two optional candidate modes preserve the previous modes unchanged:
`auto-const-scalars` substitutes stable literals only into supported
integer operations (never materializes floating constants into native
FMA recognizer operands); pure dead literal assignments can be swept by
the existing copying proof. It rewrites 17 constant operands, 20 more
copy operands, sweeps 150 rather than 116 dead assignments, compacts
to 344 rather than 378 homes (original 640).

`auto-control-scalars` additionally retains exact equality facts through
storage bindings, local assignments and stores, intersects all actual
normal/exit paths at structured branches/blocks, and resets facts at loop
headers. Every candidate fact has a typed AnTT witness. No pointer or
allocation/free effects are erased by this pass; unreachable suffixes
are removed only via existing semantic `cut_short`. The eight-fact
selection window is a search heuristic, not an execution constraint.
136 copy rewrites, 15 store operand rewrites, 17 literal operands,
225 swept assignments and 256 remaining homes. 22/22 discovery controls
(incl. divergent branch, agreed branch, nested exit1, overwritten
dependency, loop reset, storage binding, FP operand and division fault
preservation); exact copied source module/bridge proof, separate cold
native image. Previous candidate output bodies verified byte-identical
when constant propagation disabled.

Both configured-on replays used exact parent
`81e5a625cfacb7465f76d29ef84418ae46cef2fa`, changing only the existing
dead-storage gate in separate shadows. SP gate not enabled (SP FMA
candidate previously lost). Constant source bridge 3/0/0 (10,175
kernel items), image9/0/0 (57,268), SHA256
`75a9a0c5f0affa9e520c4f46e3062003019722509795107b686dc46636c78c45`.
Control source bridge3/0/0 (10,167), image9/0/0 (57,260), SHA256
`2e0273bc7d00f34d6694585cc46426e0602e46b38833d6d67b4344e08b470b3b`.
Both signed exit37, zero stubs. Static disassembly:

| native source route | nonpadding | LDR | STR | SUB | FMADD | B |
|---|---:|---:|---:|---:|---:|---:|
| c99 original |2150|729|593|314|8|80|
| all-scalar opt-in |1093|233|209|150|8|80|
| constant |1024|199|175|150|8|80|
| structured control |811|121|112|86|8|74|

Two randomized balanced 30-block rotations (all five exact executable
arms once per block; five warmups each; all exit37). Same actual FMA
source and strongest matching Rust (524,288 output checksum checks plus
alias controls), launch-inclusive wall and child user+system CPU:

| native executable | wall ms first / second | child CPU ms first / second |
|---|---:|---:|
| original current c99 |18.399 / 19.439|17.411 / 18.286|
| all-scalar enabled |6.857 / 7.142|5.807 / 6.107|
| constant enabled |5.985 / 6.384|5.029 / 5.286|
| control enabled |3.901 / 4.239|2.872 / 3.090|
| strongest matched Rust |2.369 / 2.627|1.364 / 1.502|

Structured control reduces original source wall 78.8/78.2% (4.72/4.59x)
and CPU83.5/83.1% (6.06/5.92x). Constant-only wall improves12.7/10.6%
over all-scalar; control further34.8/33.6% over constant. Still 1.65/1.61x
slower than Rust wall and2.11/2.06x child CPU. Exact opt-in source
fixture, not generalized compiler speed or default selection claim.
Raw randomized timing/load/hash records in `fma-control-timings.json`.

### Integrated structured-control requalification, 23:18 UTC

Fresh isolated configured-on `auto-control-scalars` replay on exact fork
`71b16a54c14a0b6be40703f4b2f7a53f6fe32c5b` reproduced the independently
benchmarked signed image SHA256
`2e0273bc7d00f34d6694585cc46426e0602e46b38833d6d67b4344e08b470b3b`.
Actual source bridge 3/0/0, linked Image9/0/0 (57,282 checked items), zero
stubs, native exit37. The tracked default remains off. The two independent
30-block rotations therefore remain applicable to these exact bytes.
