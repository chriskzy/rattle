# Strict packed conversion lowering (candidate, not enabled)
Run on Apple Silicon: `ANTT=/absolute/path/to/antt bash check.sh`.

This exercises the actual Stage0 MIR operation shape and typed local homes.
The recognizer rejects mismatched lane widths/counts, signedness, sizes,
overlap and frame bounds. Its candidate bytes are checked against clang
(five instructions for the small frame example), extracted from the MIR
recognizer (not handwritten in the C program), and run inside a synthetic
stack activation against signed and unsigned C scalar conversions.

The low-level `RattleArm64.PackedCast` proofs show the instruction sequence and
memory access rights, rejection on denied accesses, explicit FPCR guard,
sticky IXC state, and strict MIR conversion arithmetic. `Invariant.antt`
shows that V0 preserves actual activation register obligations, without
weakening GPR command preservation.

Still gated: ordinary source frontend lowering, default FPCR across all
reachable calls, simulated frame-local writes and lane semantics integrated
into Control's supported-body proof, and the complete signed source build.
No whole-compiler or Rust runtime comparison is claimed by this fixture.

### Frame/machine simulation milestone

`RattleMiniArm64.Statements.PackedCasts.plan_cast_sound` now ties
every accepted cast plan to its actual local homes and the complete guard.
`RattleMiniArm64Proof.PackedCasts.packed_code_runs` proves the full candidate
in the ordinary backend `Runs`/`Reaches` relation: with a valid frame base,
depths, available read/write rights and default FPCR, both frame-relative
addresses are correct, then the memory result is precisely `stored 16 dst
value old_bytes`, where `value` is the packed conversion of the original
source snapshot. It explicitly transports read/write rights through
unchanged simulation metadata; it does not assume rights for later states.
The instruction round trips are checked against actual ARM64 decode.

Check from `rattle/bootstrap/arm64/proof` with the same tool:
```sh
"$ANTT" check --no-cache --step-limit 400000000000 --memory-limit 256GiB src/PackedCasts.antt
```

This establishes the frame byte-level machine execution, not yet a complete
source statement simulation. The remaining bridge is to prove the source
MIR local values correspond to these frame bytes, lift the byte write into
the source frame/heap/local-value agreement and preserve the activation's
register obligations for the complete sequence, propagate default FPCR
across reachable calls, then route the statement through Control's
supported-body and execution proof. The ordinary compiler still does not
select this candidate.

### Activation and typed lane agreement

The full emitted candidate now preserves `HasRegisters`, word validity,
the callee-saved GPRs and low 64 bits of V8--V15, stack/thread pointers,
default FPCR, and well-formed machine bytes. Its destination write has the
ordinary `Writes` outside-region guarantee. The proof does not claim FPSR
or V0 are unchanged; their change is explicitly modeled.

`RattleMiniArm64Proof.PackedLaneHolds` ties actual frame bytes to typed
i32/u32 values for every field of a four-lane aggregate at variant zero,
using the existing `Holds`, layout, field and target-bridge proofs rather
than assuming scalar bits. The vector theorem takes a positive layout
type-depth bound. Run independently from `rattle/bootstrap/arm64/proof`:
```sh
"$ANTT" check --no-cache src/PackedLaneHolds.antt
```
Remaining: compose these typed lane reads with the full packed load and
rounded MIR result encoding; construct the new float aggregate's
`HoldsAt` and local/heap/frame agreement after the byte write. Integrate
default FPCR across call entry/return before activating Control's new
statement case. The unchanged ordinary compiler still rejects the
unsupported source path.

### Typed input and output bridge

The signed and unsigned input lemmas now compose the typed frame values
with the actual 128-bit little-endian load and each of the four strict
MIR rounding operations. The output lemmas prove that writing a packed
word yields exactly the four float lane words and re-establish the typed
destination aggregate Holds relation, given the result's lane bounds,
typing and positive layout depth. This is the data/representation bridge,
not an enabled Control statement. The remaining obligations are obtaining
the result typing and bounds from the MIR execution itself, lifting the
result into the enclosing local/heap/frame agreement, and establishing
default FPCR along reachable call entry/return paths before selecting
ordinary source code.

### Complete typed frame-byte conversion

The integer source aggregate now establishes each lane's range from its
existing typed Holds relation. A successful strict MIR integer rounding
operation produces a word below 2^32, by the IEEE format-fit and bit-pattern
lemmas. The ordinary layout encoder proves the resulting four-lane
binary32 aggregate is well-typed. The signed and unsigned cast/store
lemmas compose those facts with the actual packed load and exact 16-byte
store, establishing the destination Holds without additional lane range
or result typing premises. Positive layout depth and well-formed input
bytes remain required.

Cold check: 23 declarations admitted, zero rejected or holes, 5,597
kernel checks. The native regression passed 1,048,576 scalar-oracle lanes.
A deliberate swap of the first two output lanes in the signed theorem
was rejected; restoring the theorem passed.

This does not yet establish the enclosing local/heap/frame Ready relation
or default FPCR across calls. The normal source-to-NEON path remains
disabled; native fixture speed is not ordinary Rattled source throughput.

### Ordinary compiler frame and MIR semantics

The signed/unsigned packed candidate now derives the exact source from
`Ready.frame.has_values`, computes the ordinary MIR vector statement,
proves its successful typed local assignment, executes the emitted
ARM64 code and re-establishes `Ready` for the new locals, unchanged heap
and otherwise preserved frame. The proof reuses `after_assignment`, not
a weakened or alternative frame invariant. It is conditional on the
correct homes, shape of the typed source, readable/writable addresses,
code placement and default FPCR. Control still does not select it.

Cold: 23 declarations admitted, zero rejected/holes; 11,843 kernel
checks. Replacing the new locals with the old locals in the postcondition
was rejected; restoring the theorem passed. Native emitted-word and
1,048,576-lane regression passed again. Remaining: connect recognition
and statement selection, derive FPCR at calls and entry; run actual
source-generated code and benchmark it.

### Function-boundary FPCR preservation

The existing activation and ABI return invariants now explicitly retain
the entire FPCR register from entry through prologue, commands, branches,
synchronization and returning calls. FPSR is intentionally not required
to stay unchanged. The full ARM64 proof library checked cold: 52 modules,
1,550 declarations admitted, zero rejected, 52,274 kernel checks. This
does not yet establish that program startup supplies FPCR zero; that is
the next separately checked obligation.

### Default FPCR from modeled Darwin startup

The Darwin process model initializes FPCR to zero. The startup proof now
tracks that value through register setup, relocation, input-bound writes,
the three modeled pthread stack queries and invocation of main. The
verified internal call convention admits this default and propagates it
from the caller's activation; packed-ready lemmas derive it directly from
the normal activation instead of requiring a separate caller assertion.
The scope is this verified Darwin program and its modeled calls, not
arbitrary foreign callers or FFI that can change FPCR.

Cold full library: 52 modules, 1,551 declarations, zero rejected/holes,
52,278 kernel checks. This is still proof integration, not an enabled
source compiler path or an end-to-end runtime benchmark.

### Normal Control selection

The ordinary ARM64 backend now selects the verified packed fallback for
the exact four-lane strict i32/u32-to-binary32 MIR statement, only when
the pre-existing simple path does not provide code. Recognizer acceptance
reflects the exact source and destination types, valid disjoint homes
and sizes. A typed source is decoded into four lanes by the existing
layout round-trip; an absent source follows the ordinary fault path.
The proof establishes actual frame rights, default FPCR, MIR execution
and the continuation's Ready invariant. All other unsupported shapes
remain unsupported.

Cold full ARM64 proof library: 52 modules, 1,560 declarations, zero
rejected/holes, 52,303 kernel checks. The native candidate regression
passed all 1,048,576 scalar-oracle lanes. This establishes backend
selection; ordinary source frontend and end-to-end performance need
their own separate tests.
