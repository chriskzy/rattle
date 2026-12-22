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
