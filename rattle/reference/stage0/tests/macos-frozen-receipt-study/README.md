# Exclusive frozen-file receipt qualification (no native mapping grant)

The missing prerequisite for a real typed read-only file mapping is not
merely translating mmap's C ABI. A copied snapshot or positive preadv
result cannot mint the `PinnedBacking` capability required by the existing
file-mapping world/process model: ordinary Darwin syscall replies do not
model persistent filesystem identity, write contents, exclusive aliases
or descriptor generation through the whole sequence.

This study provides a separate checked **receipt protocol** for the exact
existing frozen-file source path. It consumes modeled concrete Darwin
Exchange records: parent fstat with 0700 directory mode, exclusive openat
exact name and flags, acknowledged write prefixes matching intended bytes,
fchmod 0400 and full writer stat, same private path read-only reopen,
full reader stat, fcntl status/descriptor flags, exact unlinkat path and
directory, the exact successful writer close, and full final fstat showing
same identity/mode/extent and zero links. A generation-preserving
inductive trace prevents a fabricated final phase from substituting for
the earlier receipts. Source short writes are checked by acknowledged
prefix, not by assuming a whole offered buffer was written.

The model **does not infer kernel memory/file contents from the reported
stat or write count**. A separate `HostPinned` witness is required for the
actual independently established inode, fd, extent, generation, byte view,
no hidden writable alias and no descriptor rebinding. That witness is an
explicit outstanding host integration obligation, not supplied by the
production runtime or by a Boolean command-line switch. No native
file-backed mmap, raw FFI, or reserved MIR tag28 is enabled. The copied
snapshot, bounded arena and native pair reads remain the production routes.

Run `ANTT=/path/to/antt ./check.sh`. The model admits 119 declarations with
zero rejections/holes. Eight adversarial mutations removing exclusivity,
prefix equality, parent mode, exact close fd, exact unlink name, final
link count, read-only flags or final identity must fail named theorems.
On Apple ARM64 the script also compiles a C control which creates a temporary
private directory and file with public macOS routines, asserts size/offset
of `struct stat`, records actual fstat/descriptor results, and reads back
all five expected bytes after unlink and writer close. The generator feeds
the captured descriptor numbers, returned metadata/flags/counts and known
call parameters into the same checked trace; buffer/path addresses are
normalized nonzero placeholders (the receipt model does not check their
provenance). This yields
150 admitted declarations with zero rejected/holes on the tested machine.
The captured raw temporary metadata is not retained in the repository.
A private single-process test still cannot prove the global host pinning
assumptions or establish a native mmap grant.
