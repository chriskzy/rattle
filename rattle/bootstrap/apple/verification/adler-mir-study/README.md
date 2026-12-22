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
