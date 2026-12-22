# Bind actual lowered Adler scalar MIR to the verified machine recurrence

This proof-only study uses a real source function adler_block(state,a,b,remaining)->u32. Its loop is the generated-byte hot recurrence from the previously measured full-program Adler workload, rewritten as a counted block with explicit initial state and result B to expose the smallest exact source/MIR boundary. The decrement remains checked; entry and loop exit are part of the proof. It is not a new compiler pass, object, or claimed optimized executable.

The script capture.py runs the real existing lower_exports frontend on block.rt and the repository's actual Apple core.rt, captures the complete typed result, extracts its entry's exact Body and Function, and requires the exact independent function digest. It preserves the entire lowered definition tail and checks whole-MIR equality between the actual captured result and the structured generated module. The frontend itself has its existing unproved status; this is a proof of the exact MIR returned by that frontend. No manually stipulated source semantics or fake types.

## Exact receipts

- Source SHA-256 d9292a5612d6ce7cee297c6bf1b37c742a35aab381c80f47768a6601f010d247.
- Fresh lowered entry 117; exact Function SHA-256 40d2d56b3e8edd66718544a5ffac641efcbbde732d2ec0004fe0b04311c00ba8. On this isolated core, whole lowered stdout SHA-256 3475d406cc3d2e11436168cc9b19a071eff69f5c736048f0daef95aded34e0ea. A later compatible core may change entry ordinal or unrelated definition tail; the checked whole MIR and independent function shape must still match.
- Cold exact captured Match: 2 declarations admitted, no rejects or holes. Cold Mir: 41 admitted, 0 rejected, 0 holes, 4778 checked kernel items. Context lookup includes the actual complete lowered program.
- Source mutation decrement by 2 instead of 1 changes the function digest and is refused by the verified-source capture path. The prior exact machine-side study separately rejects operand, branch and memory-operation mutations.

## Proof scope

The four source parameters are copied into actual MIR locals 5,6,7,8. The exact captured preheader executes without visible effects, establishes their values and retains unrelated locals. An independently proved general run-body append law permits composition of this actual preheader with the true loop and suffix, without changing non-normal flow behavior. The actual captured loop body's MIR root steps without a data-memory operation on strict positive count, including all generated temporary locals. At count zero the actual exit executes, its original suffix moves B to return local, and the actual return continuation returns a u32.

The per-iteration mathematical recurrence is equal to the prior independent full ARM64 machine model's recurrence on all four locals, using the actual generator constants and exact wrapping/checked arithmetic. By induction any legal u32 initial count gives exactly that many silent source choices and the same B as the machine register recurrence. The source_machine theorem explicitly binds the original source inputs to the actual machine state projections and invariant multiplier/increment registers; source and machine agree including zero count. The machine-side theorem already provides the fetched architectural retirement trace and exact memory preservation.

The source fixture has no escaping local addresses or observable source-memory operation inside the loop; the proof does not generalize to arbitrary memory-backed loops. There is no new approved compiler optimization yet: concrete ABI ingress, guard for zero, exit materialization/continuation composition into the production full-image theorem, source shape recognition and reference fallback still need integration. The native goal is the same five-word hot loop as optimized Rust, not a claim of exceeding it.

Reproduce: ANTT=/path/to/antt python3 capture.py. The script never invokes Stage0, builds a native executable, or writes into the source tree; all generated definitions and proof receipts are placed in a private temporary directory. An optional path argument is accepted for negative shape testing, not for weakening the exact digest.
