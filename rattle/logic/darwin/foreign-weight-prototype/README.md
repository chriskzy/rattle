# Read-only snapshot and typed foreign-C boundary prototype

The Darwin call model currently covers anonymous-zero mmap. Its
MmapOutcome is not a contract for file identity, fd/flags/offset or
immutable file-backed bytes. The next port needs a separate read-only
file-map outcome with a pinned immutable snapshot and explicit failure
and unmap semantics. The Rattle C export proof is not an incoming
foreign implementation proof. Do not expand its claim to arbitrary C,
Metal, or GPU execution.

This prototype models generation-tagged mapping ownership, checked input
extent and disjoint output bounds, a staged four-byte result, and
exactly-once successful unmap. A failed map/call leaves the model unchanged.
The distinct native Darwin C harness maps a private unnamed snapshot
whose only writer was closed, then invokes a separately compiled function
with the permitted scalar signature. A real named map is not immutable
just because it is MAP_PRIVATE or opened read-only; another writer could
change or truncate the backing file. Treat the snapshot conditions and
foreign-function behavior as explicit assumptions, not proved OS facts.

On Mac: the AnTT model passed 22 declarations, no holes. Native ASan/UBSan
passed 52,662 boundary cases, including 6,176 valid calls, no commit on
forced foreign refusal, stale token rejection across remap, logical EOF,
overlap, and exactly-once release. This does not prove the C adapter
matches the model or certify an arbitrary callee.

Run in the checkout with a built AnTT (replace the executable path as needed):

\`\`\`sh
d=rattle/logic/darwin/foreign-weight-prototype
antt/target/release/antt check --no-cache "$d/src/Lib.antt"
out=$(mktemp -d)
xcrun clang -O1 -g -fsanitize=address,undefined -Wall -Wextra -Werror \
  "$d/boundary.c" "$d/foreign.c" -o "$out/boundary"
"$out/boundary"
\`\`\`

The separate checked Darwin ABI shape uses the real x0–x5 layout and requires
a read-only private map of a pinned snapshot, an aligned offset, a matching
fd, 16 KiB page alignment and a fresh address range. It constrains protection
and bytes in the result, frames unrelated memory and permissions, and uses
a failure relation with MAP_FAILED/errno. This is a proposed relation,
not an installed Darwin transition. The abstract host adapter must still
establish descriptor identity, immutable backing, and retirement of
borrowed views before unmap.

The full positive and negative replay is:

\`\`\`sh
ANTT="$PWD/antt/target/release/antt" \
  bash rattle/logic/darwin/foreign-weight-prototype/check.sh "$PWD"
\`\`\`

## Typed Darwin file-map lifecycle (separate from anonymous mmap)

`compiler/backend/refinement/darwin/src/FileBacked.antt` now defines a
distinct host-effect interface for a read-only private mapping of an immutable,
pinned backing. Its descriptor ticket consists of an identity, generation, fd
and immutable extent. A map request must match the ticket, have a positive
length and 16 KiB-aligned file offset, stay inside the immutable file, and map
to a fresh aligned user address range. The success effect fixes the real
x0–x5 ABI, read-only page protection, logical file bytes, and framing of all
unrelated pages/RAM. Its refusal effect has MAP_FAILED, bounded errno and
unchanged permissions. The anonymous MmapOutcome cannot be used to establish
this effect.

The executable abstract ledger permits one active mapping and one synchronous
loan at a time. Mapping and loan generations are independent and monotone at
acquisition. The loan's logical interval must fit the requested bytes, not
the rounded physical mapping; a loan can neither survive retirement nor
authorize unmap while borrowed. Formal typed install/retire adapters consume
the corresponding host-effect witness, and retirement requires that the
ledger has the exact mapping and no active borrow. Proofs connect each loan
byte to its frozen file byte, establish allocation/offset bounds, exclude
physical tail access and stale tokens, and preserve state on failed unmap.

Run the cold AnTT checks and native ASan/UBSan fixture:

```sh
ANTT="$PWD/antt/target/release/antt" \
    bash rattle/logic/darwin/foreign-weight-prototype/check-lifecycle.sh
```

On Apple Silicon the host-effect module checked 35 declarations and its test
module 38 declarations, with zero rejected declarations or holes. The native
fixture passed 51,483 controlled offset/length/token cases, 8,256 valid.
It creates a private file, opens a read-only descriptor, unlinks the name and
closes the only writer before mapping at a nonzero page-aligned offset.
Darwin's public mach_vm_region confirms the actual mapped region is readable,
not writable or executable. The fixture also verifies lease/lifetime
behavior across descriptor close, exact release, and rejects page-padding
reads. Three intentionally broken native variants (release during loan,
padding accepted, stale loan accepted) and a broken proof variant (release
during loan) were rejected. Neither the native fixture nor these formal
contracts assert that an arbitrary named file cannot be changed by another
writer, truncated or replaced.

### Remaining integration bridge, not a performance claim

* The current MIR/denotation allocation operation returns **fresh zero** bytes
  and is tied to that ownership rule. Named POSIX system calls return scalar
  results; reinterpreting a returned address as an owned pointer would discard
  the required freshness/provenance proof. A distinct typed file-map operation
  must mint a read-only mapped allocation with the exact backing bytes,
  logical extent and page extent, not reuse anonymous map_pages.
* A concrete host descriptor registry must establish and retain a truly
  immutable backing ticket. Inode/fd identity at a single observation,
  MAP_PRIVATE or O_RDONLY are insufficient. Closing/reusing a descriptor
  must not rebind a live mapping to another generation. The native fixture's
  private unnamed file is one deliberately narrow construction; production
  mapped weights need an explicitly supported immutable backing mechanism.
* The extended host-process bridge below now supplies separate, typed
  file-map success/refusal/unmap effects over the actual DarwinProcess record,
  with accounting and W^X/image/trace invariants. It still needs integration
  with ordinary DarwinStep and a matching source event. The existing anonymous
  map transition is intentionally unchanged.
* A source/MIR intrinsic and code generator must then produce the typed
  operation, transfer the resulting pointer provenance and prove its
  borrow/release contract. Synchronous FFI loans must either be separately
  proved or explicitly trusted within a bounded contract; arbitrary GPU/FFI
  calls, retained pointers and overlapping asynchronous loans are not covered.

The already working Apple bootstrap snapshot copy remains the safe source
fallback. There is still no ordinary Rattle source zero-copy file map,
compiler-emitted file-map syscall, or measured mmap-vs-copy throughput claim.


## Extended host-process bridge

`compiler/backend/refinement/darwin/src/FileBackedProcess.antt` adds a distinct
extended state carrying the real DarwinProcess, a single pinned descriptor
registry with retained generation, the typed mapping/loan ledger, and a
separate file-operation trace. The registry rejects stale and inconsistent
epochs, descriptor rebinding while mapped, and ticket retirement while a
mapping/loan survives. Registration requires the process's descriptor to be
open and an explicitly supplied immutable backing; the launch-time boolean
`open_fds` is not a verified OS identity table. Arbitrary ordinary DarwinStep
operations are not interleaved with this extended registry.

The new `FileStep` relation has concrete map, refusal and unmap constructors
requiring the actual thread's ready registers, public libSystem binding and
callability, current registry ticket, and the FileBacked effect witnesses.
Success registers the exact ownership generation, updates the real process's
RAM/permissions/registers and charges the rounded Darwin page extent.
Refusal writes only the modeled errno (with writable errno range required),
charges the attempted map and refusal counter, and leaves the mapping ledger
unchanged. Retirement requires a current matching backing and no active
loan, and charges exactly one unmapping. Synchronous loan acquire/retire
changes only ownership state, not the VM process or budget.

General proofs establish W^X preservation, identical loaded image, original
Darwin trace and descriptor flags, current registry generation, and exact
page-rounded accounting. Concrete non-vacuous host fixtures map 128 logical
bytes at an aligned nonzero file offset, charge 16 KiB, refuse a map with no
installed allocation, retire a mapping exactly once, reject forged/stale
descriptor generations and demonstrate active loan guards. The subsequent typed-world extension now proves a native ARM64 continuation
to the unmap call rather than supplying its register state (see below).

The cold checks admitted all 36 FileBackedProcess declarations and all 253
Darwin process test declarations, zero rejected/holes. The native C lifecycle
fixture continues to pass 51,483 controlled cases (8,256 valid). Its three
native negative mutations and the previous proof mutation still fail, as do
new proof mutations charging logical instead of rounded bytes and accepting
an inconsistent descriptor epoch. Run `check-lifecycle.sh` for all receipts.

This removes the previously missing host accounting/permission relation,
but not source/MIR mapping provenance. Remaining integration is explicit:
a real immutable-file descriptor provider/registry that observes close/dup
and invalidates tickets; a distinct typed MIR allocation/effect (nonzero
backing content with read-only provenance); a matching source event for
DarwinStep/DarwinRun trace and resource simulation; and verified compiler
lowering/install/release of the resulting pointer. No ordinary Rattle source
zero-copy mapping or measured end-to-end mmap speedup is yet claimed.

### MiniRust owned source-memory boundary

`FileBackedMemory.antt` now pairs the existing typed native host boundary with
real MiniRust `Memory.allocate` / `deallocate` (fresh, never-reused block IDs),
rather than casting a host address to a source pointer. The logical allocation
contains pinned immutable scalar bytes with no provenance, is not writable,
and excludes rounded physical map padding. The paired event holds its internal
owner ID, threads the same backing/offset/extent/host success into the source
allocation, preserves source memory on refusal, and retires the allocation
only after host unmap success and no live loan. Concrete paired model events
exercise all three outcomes with the actual modeled DarwinProcess state; the
source-memory fixtures check first/last bytes, past-end access, malformed
descriptor/generation, overlapping allocation, writes, raw numeric address,
release, stale owner and same-address reuse with a new source provenance.

This is a boundary relation, not an implementation of a MIR opcode, ordinary
DarwinRun or a signed Rattle executable mapping a file. The MiniRust block
now has its own generation-tagged `file_pages` kind, so
the ordinary anonymous unmap and successful remap cannot retire it. The
new source-world boundary additionally refuses exposure and all anonymous
remap requests bearing this provenance, even outside the logical extent.
Legacy thread refinement fails closed on this kind; it has no file-page
layout semantics. Existing MIR runs must not mint this block or skip the
new guard; they retain their previous anonymous semantics. Full integration
still needs a distinct
source/MIR effect, a simulation invariant protecting page-rounded slack and
ordinary instructions/threads, a pinned descriptor provider, and native
runtime lowering. The C test still provides only the separate physical host
lifecycle evidence.

### Explicit typed source-world execution and actual native continuation

`FileBackedWorld.antt` adds distinct source events for a typed map/refusal,
loan acquire, scalar byte read, return and retirement. It uses real MiniRust
World and conflict history: allocation and retirement are writes; a byte
read uses the ordinary source load operation and records its access. A stale,
unborrowed, wrong-map, wrong-loan, or out-of-loan read fails; so does a second
thread's unsynchronized read of the mapping. Generic plain/atomic/wait
requests bearing file provenance cannot substitute for a loan read, and
filled syscall buffers bearing that provenance are refused by the new
typed-world guard. Ordinary legacy operations keep their previous semantics
in worlds not containing the new file kind.

The model's native byte-read constructor binds the same owned address,
live loan/index, and scalar returned value to a real ARM64 `DarwinStep` byte
load, decoded at the executable PC. Narrow native move/branch instructions
preserve ownership, world history and registry. The concrete seven-step
execution maps a 128-byte slice at an aligned nonzero file offset, acquires a
one-byte loan over its last byte, executes `LDRB W2,[X0,#127]` with result 17,
returns the loan, executes `MOVZ X1,#16384` and `BR X16` to the actual
munmap trampoline, then retires the mapping. All three intervening native
instructions project to ordinary DarwinStep; the register state is not
manually injected. Refusal has its own concrete event and does not change
source world memory or history.

This finite extended execution does not add a general MIR opcode or integrate
all ordinary DarwinRun instructions, descriptor operations, source lowering
or a native Rattle loader. It deliberately cannot mint provenance from an
arbitrary fd or pass a file pointer through an arbitrary syscall. A real
pinned backing provider, general source/host interleaving invariant, and
verified MIR/runtime lowering remain outstanding. The native physical host
test is still a separate C fixture; the model's ARM64 continuation is a checked
semantics example, not signed Rattle source execution or an mmap speedup.

### Source-visible private backing and owned request (not mmap yet)

The Apple bootstrap core now provides a real native `frozen_file` source
module. In a caller-exclusive 0700 directory, `create` writes a positive
bounded byte array (up to 64 MiB) to an O_EXCL/O_NOFOLLOW/O_CLOEXEC temporary
file. It checks regular 0400 mode, exact byte extent, device/inode identity,
and link count before reopening under O_RDONLY. The reader is a different
descriptor with checked F_GETFL/F_GETFD; the name is unlinked, the writer
successfully closed (never retried), and the same unlinked inode/extent
checked again before a non-copy owning handle is returned. No fd escapes.
A preexisting file is refused without deleting or changing it. This protocol
is conditional on exclusive access and descriptor ownership; it is not
protection against arbitrary same-UID or privileged actors.

`prepare_map` consumes that owner into a distinct typed read-only request
with positive logical extent and a 16 KiB-aligned offset. Shape failure
returns the intact owner. A successful request can explicitly copy the
slice or return its original owner. It cannot call or disguise the anonymous
mapping intrinsic. The compiled source fixture checks this moved-owner
request path, invalid alignment/extent, preexisting canary preservation,
unlinked-name disappearance, two distinct simultaneously retained inodes,
exact copied bytes, descriptor release and complete scratch cleanup.

`PinnedProvider.antt` links matching acquisition receipts to the typed host
registry, conditioned on an explicit no-live-writer/no-named-alias ownership
witness. It proves exact read-only flags, successful writer close, identity
and extent, and fd/generation preservation; a current open reader is still
required. Tests reject wrong inode, wrong mode, missing cloexec, partial
write, linked file, failed close, write descriptor, malformed range and
other faults. The physical C fixture remains separate evidence for read-only
kernel mappings. This source provider builds and runs as signed Apple Stage 0
code, but its entire source contract is not proved by the bootstrap's
`--unproved` flag; its backend and linked-image proof gates remain active.
Run the source fixture with empty skip/stub allowlists and use
`reference/stage0/tests/macos-frozen-file-source/check-built.sh` to inspect
the actual acquisition MIR, check signature/proofs and run the native output.

### Exact remaining compiler integration path

Do not add a bare `mmap` POSIX row or route this request to `map_pages`.
The existing path returns provenance for zero-filled anonymous pages only:

1. Add a new typed, non-aliasing file-map acquisition/release intrinsic and
   source owner type in `reference/src/Encoding/Lang.antt`, body intrinsic
   elaboration, compiler MIR grammar/serialization (`compiler/mir/specs`,
   `bootstrap/recheck/types/mir-types.antt`), and target support
   (`logic/semantics/language/src/Syntax.antt`, `Target.antt`).
2. Lower it to a distinct `MemoryOp`/`Request` via
   `logic/semantics/denotation/src/Intrinsics.antt` and `Operations.antt`.
   Carry the provider's owned identity/generation and file-relative offset
   into the new `file_pages` allocation, rather than minting provenance from
   a numeric pointer. Integrate the checked `FileBackedWorld` events, borrowing,
   races, refusal and page-rounded slack into `RattleMachine.World`, progress,
   effects/ownership and resource-use proofs. Old targets reject this kind.
3. Extend backend runtime symbol enumeration, survey/Control lowering
   (`bootstrap/backend/src/Control.antt`), ARM64 call code and linker
   (`bootstrap/arm64/backend/src/Runtime.antt`,
   `bootstrap/arm64/proof/src/{Linker,Local}.antt`) with a distinct read-only
   private file mapping routine and exact actual ABI/errno. The existing
   `map_pages_code` always emits RW anonymous mapping, never this.
4. Replace the launch-time `DarwinProcess.open_fds` Boolean abstraction for
   provider-backed descriptors with a current identity/generation registry
   observing open/close/dup/rebind and preserving the no-write scope.
   Existing stat/open contracts are insufficient to infer global ownership.
   Integrate the explicit file host effects and source world into ordinary
   `DarwinStep`/`DarwinRun`, fairness, behavior and `Claim` with file-aware
   trace/resource accounting and matching MIR events. Recheck all affected
   ordinary compiler/refinement paths before declaring native zero-copy.

The current complete typed example proves real ARM64 byte load and retire
through the separate file-world model. The source provider only prepares an
owned request and uses bounded copied reads. There is intentionally no new
ordinary MIR opcode or native source file-backed mapping yet.

### Reserved canonical MIR request (now a distinct, fail-closed tag)

A real append-only MIR intrinsic tag, `file_map_readonly_request` (packed
tag 28), now exists in the canonical language/packed MIR enum, parser,
meaning, source lowering and quote paths. Existing anonymous map and remap
tags 15 and 27 are unchanged. Its six scalar operands are an i32 descriptor,
u32 device, u64 inode, u64 provider generation, u64 aligned offset and
usize extent; the reserved result is an isize status/token, never a raw
pointer. The Apple reference frontend recognizes the dedicated attribute on
the core crate, not the generic system-call attribute.

All ordinary targets deliberately refuse the new tag. The typechecker has
an explicit theorem that it cannot enter a verified ordinary MIR program,
and ordinary denotation has no action. Stage 0 simple and runtime paths
explicitly return no code for it, proved separately; the x86 baseline,
interpreter and optimizing source implementations also decline/fault rather
than alias it to map_pages. The current source bootstrap does not expose
the call on the standard core. A compiler-only extension and negative
fixture in `reference/stage0/tests/macos-file-map-request-source` prove
actual frontend emission: the generated MIR contains precisely this
six-scalar intrinsic, the target lists that function uncompiled, the
linked-image supported-body proof refuses it, and no native output is
published. Never execute this negative fixture's intermediate binary.
`check-refused.sh` verifies the receipt; `check-schema.sh` checks the actual
packed parser and its preserved tags with the repository stand-ins.

The matching scalar adapter in `PinnedProvider.antt` requires an explicit
private ownership witness and current registered backing/generation. It
accepts only exact reader fd, device/inode, current representable generation
and valid logical range, proves the decoded request has the typed
FileBacked shape and registry lookup, and rejects stale or forged words.
It does not mint a ticket from six matching integers alone. Current
ordinary MIR has no successful native file-map path: the separate typed
FileBackedWorld relation and dynamic descriptor acquisition still need to
be integrated into Request/World, ordinary DarwinRun/Claim, and verified
runtime lowering before any target can enable this tag or return a token.

The Mac regression source from the previous section still builds and runs
with zero skips/stubs and the ordinary anonymous-copy fallback kept as a
separate MIR function. The packed schema checks and native Stage 0 proofs
are performed; the other production compiler source mirrors are updated
but a full self-hosted production compiler build is not claimed.

### Reusable caller scratch (a real `pread` bridge, not mmap)

Apple `ReadOnlyRequest.copy_into` now copies a positive validated
request-relative subrange directly into an exclusively borrowed fixed caller
array. No anonymous map or file pointer escapes this path; the original
snapshot fallback remains separate. Partial kernel replies advance only
within the requested file range and buffer; a failure never claims exact
completion. The matching `ScratchRead.antt` proves chunk bounds, signed
file offsets, strict progress and prefix-preservation obligations conditional
on the valid borrowed allocation and existing request/host semantics.
The signed native fixture and exact MIR checks exercise reused buffers and
invalid-range canaries. This is not native mmap or a source-level borrow
proof in Stage 0. See `reference/stage0/tests/macos-frozen-scratch-bench` for
matched native measurements and unchanged reserved-tag refusal scope.

A further owned `ReadOnlyTile<N>` moves the checked request and validates
its fixed subrange once. The direct first-read path avoids address conversion
and loop construction for complete replies, and the tile supplies scalar
exact-completion status without rechecking a private immutable range each
time. Its final signed test also covers an aligned nonzero file offset and the
last five bytes of the final partial page, followed by recovery and reuse of
the owning request. Native pread copy semantics and reserved tag refusal are
unchanged; no zero-copy file mapping is introduced.

### Bounded reusable anonymous copy arena and missing vectored I/O

`ReadArena` is now a source-level owned reusable anonymous scratch option,
with a checked contiguous pread adapter and complete-prefix publication.
Its exact signed fixture covers a 16 MiB anonymous capacity, changing offsets,
shape refusal retaining old bytes, private fixture-only real EBADF hiding old
publication, reset and final release. This is a bounded copied-reader API,
not a complete general heap, file mmap or 64-GiB tensor mapping implementation.
See `reference/stage0/tests/macos-frozen-arena-source` for the matched
reusable batch versus per-tile source/Rust controls and formal range proofs.

The Darwin `preadv/readv` rows are **not** sufficient for safe source use:
`logic/darwin/calls/src/SystemCalls.antt`'s `out_iov` records the descriptor
array but no referenced output buffers, and `compiler/backend/refinement/darwin/src/LibSystem.antt`
explicitly refuses `in_iov` and `out_iov`. Linux's existing verified
`logic/linux/calls/src/Vectored.antt` supplies the reusable 16-byte descriptor
parser (`buffers_in`, preserving pointer provenance), staged list footprint,
validated count and sequential partial-result (`has_used`) semantics.
A Darwin port needs narrowed actual count ABI, descriptor/list rights,
validated non-overlapping pointed buffer ranges, exact aggregate/prefix
reply lengths and corresponding source/host list equivalence. Do not just
expose the row or remove refusal while those indirect memory effects
remain unmodeled.
