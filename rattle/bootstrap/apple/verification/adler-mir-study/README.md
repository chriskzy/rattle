# Bind actual lowered Adler scalar MIR to the verified machine recurrence

This exact-shape opt-in study uses a real source function adler_block(state,a,b,remaining)->u32. Its loop is the generated-byte hot recurrence from the previously measured full-program Adler workload, rewritten as a counted block with explicit initial state and result B to expose the smallest exact source/MIR boundary. The decrement remains checked; entry and loop exit are part of the proof. It now emits or verifies a concrete Apple relocatable object through the existing full export theorem, but not a general loop compiler pass.

The script capture.py runs the real existing lower_exports frontend on block.rt and the repository's actual Apple core.rt, captures the complete typed result, extracts its entry's exact Body and Function, and requires the exact independent function digest. It preserves the entire lowered definition tail and checks whole-MIR equality between the actual captured result and the structured generated module. The frontend itself has its existing unproved status; this is a proof of the exact MIR returned by that frontend. No manually stipulated source semantics or fake types.

## Exact receipts

- Source SHA-256 d9292a5612d6ce7cee297c6bf1b37c742a35aab381c80f47768a6601f010d247.
- Fresh lowered entry 117; exact Function SHA-256 40d2d56b3e8edd66718544a5ffac641efcbbde732d2ec0004fe0b04311c00ba8. On this isolated core, whole lowered stdout SHA-256 3475d406cc3d2e11436168cc9b19a071eff69f5c736048f0daef95aded34e0ea. A later compatible core may change entry ordinal or unrelated definition tail; the checked whole MIR and independent function shape must still match.
- Cold exact captured Match: 2 declarations admitted, no rejects or holes. Cold Mir: 41 admitted, 0 rejected, 0 holes, 4778 checked kernel items. Context lookup includes the actual complete lowered program.
- Source mutation decrement by 2 instead of 1 changes the function digest and is refused by the verified-source capture path. The prior exact machine-side study separately rejects operand, branch and memory-operation mutations.

## Proof scope

The four source parameters are copied into actual MIR locals 5,6,7,8. The exact captured preheader executes without visible effects, establishes their values and retains unrelated locals. An independently proved general run-body append law permits composition of this actual preheader with the true loop and suffix, without changing non-normal flow behavior. The actual captured loop body's MIR root steps without a data-memory operation on strict positive count, including all generated temporary locals. At count zero the actual exit executes, its original suffix moves B to return local, and the actual return continuation returns a u32.

The per-iteration mathematical recurrence is equal to the prior independent full ARM64 machine model's recurrence on all four locals, using the actual generator constants and exact wrapping/checked arithmetic. By induction any legal u32 initial count gives exactly that many silent source choices and the same B as the machine register recurrence. The source_machine theorem explicitly binds the original source inputs to the actual machine state projections and invariant multiplier/increment registers; source and machine agree including zero count. The machine-side theorem already provides the fetched architectural retirement trace and exact memory preservation.

The source fixture has no escaping local addresses or observable source-memory operation inside the loop; the proof does not generalize to arbitrary memory-backed loops.

## Source-selected object

The normal renderer refuses this function. With the exact opt-in, relocatable macOS exports and the latency policy, the driver attempts the compositional certificate only after the ordinary renderer returns none. The captured function digest and whole typed MIR still have to match. The source denotation and concrete fetched ARM64 recurrence establish the existing DirectExportCheck and the actual assembled bytes go through the existing ImplementsExports theorem. The output is installed atomically only after successful proof. Default and unsupported artifacts retain the ordinary refusal.

The generated object has 17 instructions total, seven in the scalar positive-count loop, including compare and branch. It supports all u32 initial inputs, wrapping arithmetic, zero count, and the exact source continuation. No arbitrary assembly is accepted. Cold Match 2, Mir 48, Small 67, Direct 3, Abi 29, Object 2 admitted; no rejects/holes. Abi proves a separate full machine wrapper and is not used to claim a faster emitted loop. Exact object SHA-256 83bb46d1961c824a0daf3197d7fd4c5b8c78c3f90d396d93cf4b448fa12d667a (440 bytes). The fresh source-selected build produced these identical bytes. The default build refused the function. Mutating one text byte at file offset 352 (the MADD destination) was rejected by the cold exact Object proof, exit 1, after all five independent imported proof checks passed.

Reproduce (from repository root with a compatible AnTT checker):
```sh
ANTT=/path/to/antt RATTLE_COMPOSITIONAL_ADLER_STUDY=1 \
  bash rattle/bootstrap/apple/build.sh --prefer-latency --object macos \
  rattle/bootstrap/apple/verification/adler-mir-study/block.rt /tmp/adler.o
ANTT=/path/to/antt python3 rattle/bootstrap/apple/verification/adler-mir-study/capture.py --verify /tmp/adler.o
```
No Stage0 build. The direct capture accepts an optional source path solely for negative shape testing. Generated definitions and proof receipts are retained in a private temporary directory.

## Matched native timing

M4 Max, exact four-argument export, identical recurrence and output. Every timed round checks equal checksum. C reference with defined unsigned wrap; 806,952 native oracle comparisons across 3 variants, including 0/1/2/255/256/5552/5553/65535 counts, arbitrary initial state, zero, signed boundary and max u32. The signed native dylibs are called via the same C harness. An optimized Rust scalar loop and stronger grouped Rust (four independent affine-generator jumps and weighted checksum) are both controls. Twelve rotating measured rounds after four warmup rounds. ns/call medians:

|Count|Rattled exact source object|Rust scalar -O3|Rust grouped -O3|
|---:|---:|---:|---:|
|0|1.107|1.048|1.260|
|1|1.287|1.179|1.287|
|16|7.096|6.158|4.728|
|256|242.740|240.594|81.427|
|5552|5807.761|5778.531|1815.843|

Near scalar Rust performance on large blocks, **not faster** than the grouped Rust control (3.2x faster at 5552). The previous independently measured complete generated-byte source program is not the same ABI/workload. Do not compare its elapsed times to this exported kernel. Both raw sweeps and actual disassemblies are retained. The previous stronger Rust grouped implementation is the next target for a verified grouped recurrence.

## Four-step grouped refinement (separate opt-in mode 2)

The grouped arithmetic module proves the three derived affine jumps, exact modular weighted checksums for arbitrary initial u32 values, count subtraction and group+tail decomposition including count zero. GroupMachine binds the exact 47 assembled instruction words to those semantics: all positive groups execute four mutually independent generator MADDs, then weighted accumulation, count subtract 4 and branch. The tail retains the true scalar recurrence. The branch condition, instruction fetch, preserved registers/memory/SP/vectors, actual result and return to x30 are fully proved, with all written GPRs below 16. GroupDirect binds this to the same actual original typed MIR, then the existing object theorem checks exact relocation-free Mach-O bytes. No assumptions about initial checksum range or count divisibility.

Mode 2 is selectable only under the same export/latency/macOS guards; mode 1 remains the separate scalar path and default remains unchanged. Use the command above with RATTLE_COMPOSITIONAL_ADLER_STUDY=2. GroupMath 20, GroupMachine 163, GroupDirect 3, exact GroupObject 2 admitted cold; no rejects/holes. Exact verified object SHA-256 93bd48b7300a1464b81d5cbd31e4434eeb28294e77ac7c48e21a4e627ce25849. A mnemonic assembler first produced identical text but a different section attribute, correctly refused by the existing object guard; the checked object uses the same explicit instruction-word emission convention as scalar. The readable source is retained only for inspection.

Four-arm exact native retest: 1,075,936 oracle checks across signed dylibs (both verified objects, scalar Rust and grouped Rust), same inputs and rotating order as prior. Median ns/call:

|Count|Rattled scalar|Rattled grouped|Rust scalar|Rust grouped|
|---:|---:|---:|---:|---:|
|0|1.1321|1.5460|1.0746|1.2896|
|1|1.2869|1.8029|1.1804|1.2902|
|16|7.0529|4.8079|6.1650|4.7254|
|256|245.7292|82.9168|243.6040|82.3648|
|5552|5795.9375|1853.6253|5784.2710|1831.7292|

Grouped Rattled is 3.13x the previous exact scalar Rattled throughput at count 5552 (68.0% less elapsed), within 1.2% of strongest grouped Rust. It is slower for tiny counts and not a Rust win. It does not imply general codegen parity. Both candidate variants remain explicit opt-ins. No comparison to the earlier complete program is claimed.

## Full architectural vector certificate (separate opt-in mode 3)

This third route does not weaken the original scalar verifier's preserved-vector contract. It proves a distinct exact full-model certificate over immutable fetched bytes and the real RattleArm64.Step relation with no data-memory rights. The new certificate preserves GPR16+, full V8–V15, vector indexes outside the architectural register range, stack, FPSR/FPCR, TLS, exclusive monitor and all data memory. Only documented volatile vector registers may differ. The actual typed original source and result are tied to the same source MayEnd theorem. Symbol, complete relocatable object metadata, byte count and code are verified from actual artifact bytes, not asserted. The proof is for this exact single source shape with unchanged fallback/default, not general vector compiler emission.

Proof of the four-lane generator initializes reverse affine states via scalar MADD and FMOV/ZIP pairs, then executes MUL, ADD, prior ADD and USRA, count decrement and conditional branch. The final checksum reconstruction and scalar tail are exact on arbitrary u32 initial values/counts, including zero and non-divisible counts. All 67 instruction words are fetched through the actual immutable image mapping contract and verified against the concrete object. Cold PackedFour26, LaneFour40, VectorExport13, VectorHot22, VectorBytes5, VectorTrace141, VectorProgram82 all admitted, 0 rejects/holes. Fresh mode3 driver and final byte comparison passed, exact object SHA-256 376715b2625d40fcde47ae16a61f444f7cff4bca71df4c0c1f2ac6249e6e32ad. Capture now explicitly rejects proof summaries without zero rejected and zero holes.

Reproduce with the same mode1 command above, using RATTLE_COMPOSITIONAL_ADLER_STUDY=3. The direct capture path requires actual --emit or --verify and --vector4. Exact native signed dylib 407,500 oracle comparisons including all four matched controls. At count5552 (ns/call, rotating 12 measured rounds): mode3 vector4 1731.938, equivalent Rust width4 1293.510, strongest Rust width40 299.000, earlier mode2 grouped scalar 1851.365. Thus mode3 is 6.45% less elapsed than earlier verified grouped scalar, **not competitive with the strong Rust control**. This is an actual architectural proof and source-selection infrastructure win, not a 20–30% speed victory over Rust. Wider pair-rotated schedules are being explored separately.

Negative exact full-model object control: changed a byte of the vector USRA instruction at file offset 312+0x80. Cold VectorBytes theorem refused the artifact (4 admitted, 1 rejected, zero holes); the exact code-byte premise is not optional.

Integrated current fork requalification at 22:25 UTC: preserved the existing `vec_zero128` decode path when combining the exact MLA/USRA instruction model. Current mode3 source lowering found entry166, full captured MIR guard matched, all 13 module receipts total 498 declarations with zero rejected/holes, final object exactly SHA256 `376715b2625d40fcde47ae16a61f444f7cff4bca71df4c0c1f2ac6249e6e32ad` (same previously measured native artifact). Current ARM model suite 174/0/0 plus focused DotCast 13/0/0 and IntegerAccumulate25/0/0 with verified cache; native integer-accumulate replay independently checked 6,291,456 lanes and 1,572,864 FP-status cases. Same narrow opt-in scope and strong Rust controls, no new timing claim from the requalification.

### Width 24, preliminary machine recurrence (not a verified object)

`Lane24.antt` proves the six-vector delayed affine recurrence, `VectorUnit.antt` its exact four-instruction MLA/USRA or MUL/ADD/USRA group, and `Hot24.antt` the alternating register allocation (normal→rotated→normal) and final odd group. Cached checker receipts were 62, 35 and 68 admitted declarations, respectively, zero rejects/holes. This standalone proof study requires the exact MLA/USRA model and is not registered in the production capture mode; fetched immutable trace, setup and reconstruction are still unproved. The handwritten experimental source and timing are provided independently: 407,500 native oracle checks passed. At 5,552 elements it measured 303.146ns against the stronger width40 Rust at 297.312ns; at 65,535, 3,441.04ns against 3,352.71ns. This is not a Rust speed win. It is a promising schedule that is ~6× faster than the earlier grouped scalar fixture but cannot yet be called source-certified.

### Mode 4: actual source-selected width24 certificate

`RATTLE_COMPOSITIONAL_ADLER_STUDY=4` is an exact opt-in after ordinary renderer refusal under the same macOS relocatable-export/latency/typed function guards. It uses six independent vector state/sum/prior sets, alternating register rotations in each paired iteration, one safe odd block, packed horizontal reconstruction, and scalar remainder. The explicit code object is linked to actual immutable byte reads, actual full ARM instruction semantics, exact captured source/MIR and return denotation, and a strict ABI/memory preservation proof. The previous mode3 object remains an independent checked fixture used solely for reusable scalar-tail lemmas; it is assembled separately and never substituted for the mode4 artifact.

Fresh source build (not a standalone hand-inserted artifact) matched entry117 and verified SHA-256 `5fe4af3698d957d10cdd691c6a83cde40d668445094341d35b4399a6de4bd461`. WideInit124, WideLoop43, WideReduce10, WideFinish108, WideTrace396, WideProgram65, WideBytes5, AffineGeneral43, Lane24 62, VectorUnit35, Hot24 68 declarations admitted cold, zero rejects/holes; prior mode3 and exact Match/Mir also checked cold. Changing one actual USRA byte at object offset 312+0x168 independently refused WideBytes (4 admitted,1 rejected,0 holes; exit1). The generated object is byte-identical to the separately assembled canonical words. Requires the separately reviewed MLA/USRA and ADDV full-model operations.

Signed exact native dylib passed 509,375 oracle comparisons across all five matched controls. At 5,552 elements rotating medians ns/call: mode4 300.750, mode3 1,725.844, mode2 1,842.865, strongest Rust40 294.844, equivalent Rust24 345.229. At 65,535: 3,420.210, 20,775.000, 21,537.915, 3,351.460, 4,169.165. Thus 6.13× throughput vs verified scalar grouped mode2, 5.74× vs verified width4, 14.8% higher throughput vs width24 Rust, but ~2% slower than the stronger width40 Rust. The full matched vectorized workload is now close to the strongest Rust control; there is no claim of an overall Rust speed win.

Integrated current fork requalification at 22:43 UTC: the exact model-only
ADDV update (no source Fold selection) preserves the current zero-vector and
MLA/USRA decoding. Current ARM model suite174/0/0 and focused PackedReduce12/0/0
verified with cache. Mode4 actual frontend entry171, complete captured MIR
and immutable object certificate passed, all current checker module receipts
zero rejections and holes. Final object SHA256
`5fe4af3698d957d10cdd691c6a83cde40d668445094341d35b4399a6de4bd461`, byte-identical
to independently timed exact native candidate. The strongest fair Rust width40
remains approximately 2% faster; a newer equivalently split banked prototype
still needs its own source and full-model proof. This is not general SIMD or
compiler-wide parity.
### Mode 5: exact 32-wide split NEON UZP/UDOT schedule

`RATTLE_COMPOSITIONAL_ADLER_STUDY=5` extends the same exact guarded source-selection path (default unchanged). Mathematical identity: for each 32-output block, each of eight independently advanced four-lane vectors supplies high bytes through existing UZP2; two unsigned dot products per 16 bytes accumulate sum and weighted sum. Each half has its own total, prior and weighted accumulators. Two alternating register banks return to the original layout, avoiding copies while keeping the entire workload in volatile registers. One odd block and scalar tail preserve all u32 inputs, including zero. No new ISA assumptions; exact existing UDOT, UZP2, MLA and ADDV semantics and full machine fetch/ABI/memory certificate. A separate canonical mode3 fixture only supplies reusable tail lemmas.

Fresh source-selected driver matched actual entry117 and object SHA-256 `d94b9040c29f2eb82f359cbd13985e0bc186d0e0537d084ea9bdf05787c2a6b5` byte-identical to independent words. Cold Lane32 70, Dot32Math30, Dot32Hot166, Dot32Init169, Dot32Finish29, Dot32Trace343, Dot32Loop43, Dot32Program74, Dot32Bytes5 admitted, no rejects or holes; exact typed Match/Mir and earlier scalar/vector4 dependencies checked. Mutating one actual UDOT object byte at 312+0x21c fails Dot32Bytes (4 admitted/1 rejected/0 holes, exit1). Three fresh rotating signed native sweeps each passed 509,375 oracle comparisons (1,528,125 aggregate). Pooled median ns/call at 5,552 elements: mode5 250.698, equivalently split optimized Rust32 UZP 255.094, split Rust32 TBL261.760, prior strongest width40 Rust298.156, verified mode4 304.834. At 65,535: 2,731.245, 2,751.665, 2,842.085, 3,402.910, 3,482.915. Thus mode5 is nearly parity with the strongest equally optimized Rust (1.75% and 0.75% throughput advantage in these sweeps), and 21.6% and 27.5% higher throughput than prior verified mode4. It is not a 20–30% win against the equally optimized Rust control, nor an overall language speed claim.

Research iterations (native only until selected exact schedule above): TBL/UDOT reduced instruction count but a shared accumulation dependency chain limited throughput; a pair-rotating spare-bank schedule reduced copies but initially did not beat matching Rust. Splitting total, weighted and prior dependencies increased throughput materially. Crucially, giving Rust the same independent accumulators catches up: the selected assembly originally measured247.927ns vs Rust248.094 at5552 and2696.045ns vs Rust2681.46 at65535. All controls use equivalent wrapping algorithm and exact oracle checks. Further cross-bank interleaving (18 variants,2,037,500 oracle comparisons) produced only ~1% changes, no reliable stronger win. Raw timing files, labels, Rust controls and generators included; nonselected experimental variants are not production certificates.

### Mode 6: proof-informed reverse-window initialization

`RATTLE_COMPOSITIONAL_ADLER_STUDY=6` selects the same exact typed source, untouched certified mode5 hot/finish/tail semantics, but initializes the eight state vectors with two chains of vector reverse-affine jumps (reverse4 and reverse16) rather than 32 serial scalar inverse steps. Object shrinks by 37 instructions. The old modes remain independently available. Modular reverse-window identities, actual vector setup, fetched object trace, loop control, exact typed source result, full ABI and immutable object are all checked. No ISA addition.

Fresh exact source driver entry117, SHA-256 `04731742391016bdc24ffdcef13a99ca6d8f622e99f9c906bf8f6a51be8627c3`, byte-identical to separate canonical assembly. Cold RevWindow16, DotWindowInit50, DotWindowTrace67, DotWindowLoop10, DotWindowProgram57, DotWindowBytes5 declarations, zero rejects/holes, along with all mode5 and earlier requirements. Changed actual setup MLA byte at 312+0x88 refused cold (4 admitted,1 rejected,0 holes, exit1). Three signed exact sweeps each passed611,250 oracle comparisons (1,833,750 total). Each sweep included equivalently optimized Rust vector-window and independently vector-affine initializations.

Pooled ns/call (36 rotating measured rounds) at counts256 / 5552 / 65535:
- mode6 exact: **12.688 / 229.781 / 2682.290**
- strongest of four equally tuned Rust controls by corresponding pooled median: **12.438 / 232.292 / 2703.540**
- prior verified mode5: **17.636 / 247.948 / 2714.170**
Thus relative to mode5, 39.0% / 7.9% / 1.2% more throughput. Against the strongest fair Rust control, near parity (2.0% slower,1.1% and0.8% faster throughput respectively), not a broad Rust 20–30% win. Exact native output, matched observable u32 wrapping semantics; no overall compiler or language superiority.

Three iterative setup strategies measured: scalar reverse stride plus vector affine construction, wide seed vector, and compact reverse-window chains. Equivalent Rust controls received the same mathematics; no isolated win reported against weaker old Rust setup. Additional indexed UDOT and width40/48 schedules (3,260,000 matched checks in the three sweeps) failed significant improvements; retained only the verified split-window initialization. Raw labels, timings and generators included; all nonselected variants are native experiments, not certified objects.

### Reusable straight-line trace and cold whole-project checks

The mode6 trace now uses `StraightSegment.antt`: a generic byte-bound cell with exact decoder equality, total instruction semantics and sequential PC advance. A structural trace proof composes arbitrary straight segments, including exact address wrap at the end; all conditional/indirect branches remain separate checked retirements. The mode6 object mapping proof shrank 656→352 lines (46.3% less), 67→40 local declarations plus six reusable segment declarations, without changing emitted bytes, source or machine semantics. Exact source build of the compact proof reproduced the same mode6 SHA-256.

`RATTLE_ADLER_WHOLE_CHECK=1` optionally checks the complete generated proof project in one cold AnTT invocation. Every expected local module and exact declaration receipt must appear, with zero rejects/holes and a matching aggregate inventory. Default per-module cold gate remains unchanged. This uses no cache, skipped modules, unsafe axioms, or relaxed proof limits. Optional `RATTLE_ADLER_PROOF_JOBS` is a positive thread count (default1).

Current generated mode5 proof: 25 local modules,1,479 declarations,0 not admitted,0 holes; 43 libraries and1,207 modules checked in43.74s wall versus89s sequential per-file receipt interval. Generated compact mode6: 32 modules,1,663 declarations,0 rejected/holes,46.029s cold check vs128s prior per-file receipt interval (2.78× lower wall duration for this phase). The actual fresh source-selected mode6 artifact was byte-identical. Negative full-project check of changed UDOT bytes and a separate typed but semantically false theorem in a local unused module refused, exit1. This is verification/build throughput, not runtime execution speed.

Integrated fork requalification (2026-12-22 23:04 UTC): exact actual frontend
entry171, whole cold proof 32 local modules, 1,663 admitted, zero rejected or
holes (46.993s), mode6 object SHA256
`04731742391016bdc24ffdcef13a99ca6d8f622e99f9c906bf8f6a51be8627c3`, identical
to the independently timed object. Opt-in unchanged; no general Rust win.
