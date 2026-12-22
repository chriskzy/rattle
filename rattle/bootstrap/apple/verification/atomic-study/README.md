# Apple arm64 atomics: native leaf boundary study

**Scope: standalone ISA and ABI test, not a compiler/source threading port.**
This study compares Rattle's existing ARM64 decoder and encoder to Apple
Clang and executes the exact proved words on Apple Silicon. It preserves
the existing proof gates and never substitutes ordinary loads/stores for
atomic operations.

## Run

On an Apple Silicon Mac with Xcode Command Line Tools, use an existing
AnTT checker:

```
ANTT=/path/to/antt ./check.sh
```

The test checks 42 declarations without cache or holes: encoding and
decoding LDAR, STLR, CASAL, LDADDAL and SWPAL at 8, 16, 32 and 64 bits,
plus DMB ISH. It rejects a corrupted 64-bit STLR encoding. The raw
instruction object is then compared byte-for-byte against independent
Clang mnemonic assembly; all five operations and four sizes run
natively. The barrier proof is an encoding check only.

The C fixture checks 80,000 serial width fixtures with wraparound,
successful and failed CAS, old value, and adjacent-byte canaries.
Four pthreads exercise 80,000 contended increments through each of
fetch-add and CAS; a separate two-thread loop performs 20,000
release/acquire payload handoffs. These tests demonstrate observed
native behavior, not a proof of arbitrary thread interleavings or a
general Apple memory model.

## Why this is not yet source atomics on Mac

- The separate Linux/ARM64 bootstrap already lowers atomic load, store,
  RMW, exchange and barrier via `bootstrap/arm64/backend/src/Statements/Atomics.antt`.
- `compiler/backend/refinement/arm64/src/{Decode,Step}.antt` models these
  instructions. `compiler/backend/refinement/darwin/src/{Instructions,Process}.antt`
  already models Darwin instruction rights and atomic effects (including
  shared-memory permissions and exclusive monitors); its tests include atomic-add
  refinement, byte permission rejection and CAS mismatch.
- Apple Stage 0's own `bootstrap/apple/core.rt` has no atomic intrinsic
  declarations; its independent Frame/Arm64 lowering has no atomic paths.
  Its Darwin runner chooses ordinary memory requests using `plain_choice`
  and lacks the corresponding shared-memory step bridge.

Smallest integration: first introduce an explicitly typed unsigned-word
atomic load/store pair with naturally aligned memory. Reuse existing
intrinsic IDs and acquire/release instructions, and connect the
shared-memory request to Darwin's atomic instruction rights/effects with
a proof of source-to-machine simulation and address/size bounds.
Do not model these as plain loads/stores. Reject unsupported widths,
non-owned/unshared misuse, or unsupported target profiles. Only then
expose swap/CAS/fetch-add and build sharing, thread creation, scheduling,
TLS and wait/wake on top. This study alone proves neither that bridge nor
thread safety, and changes no source compiler behavior.

## First source-world bridge receipt

`Bridge.antt` is a separate 9-declaration proof fixture. It couples a
concrete age-zero source-world release/acquire across two thread IDs
to the existing ARM64 memory model at each of 8, 16, 32 and 64 bits.
A failed mapping or either failed transition has type bottom, so the
positive checks cannot pass vacuously. It also checks that release
waits for an earlier buffered store, succeeds after flushing, and
rejects misaligned memory. A mismatched source-only stored value is
deliberately refused in all four widths.

This does not establish a general invariant over arbitrary message
ages, world-view changes, and processor states. The existing
`refinement/arm64/src/Memory.antt` contains
`acquire_load_refines_world` (latest-value equivalence subject to its
coupling invariant) and `release_store_commits` (memory update and
outside-byte preservation). A general bridge still needs to preserve
the source history/ownership/thread views: source `World.perform_atomic`
updates them, while Apple Stage 0's deterministic runner only handles
ordinary memory. Thus the source compiler must continue to reject
atomic intrinsics until the actual shared-memory simulation is wired.

## Generic source history coupling (conditional theorem)

`History.antt` adds seven declarations checked without cache:
* `acquire_source_exact` and `release_source_exact` derive exact source
  world transitions for age-zero operations under explicit successful
  memory, message and race-check premises.
* `acquire_coupled_latest` combines the actual source effect with the
  existing ARM64 `Coupled` latest-value correspondence.
* `release_coupled_latest` combines the exact source publication with
  the ARM64 release-store commit, no preceding pending stores and
  outside-byte preservation.
* `acquire_inherits_published_access` and
  `published_release_seen_by_acquirer` prove that a race-checked reader
  which acquires the published message inherits its view and learns
  the producer's access number, rather than merely reading the bytes.

Dropping the release message's view is rejected. These conditional
theorems do not establish that a real compiled instruction always
satisfies their premises. To enable the source compiler, the proof
must establish the latest-message equality and aligned/owned address
projection from the full execution invariant, prove successful
`record_access` and `store_bytes` from the matching shared-memory
permission and instruction transition, and preserve `Coupled` after
source and machine releases. In particular, arbitrary pending stores
from other threads, age choices, thread creation/join, fences and
waiting are not covered. The generic ARM64 bootstrap already emits
LDAR and strong atomic RMW; its emission is reusable but does not
alone provide the Apple Stage 0 simulation. Keep source atomics
unavailable until those obligations are discharged.
