# Bounded two-buffer Darwin positional read adapter (qualification study)

This is a qualification model, **not** a new native compiler syscall. Ordinary
Darwin `preadv`, `pwritev`, `readv` and `writev` remain refused. Do not
enable them merely by removing the current `LibSystem` switch: the table
models descriptor reads but not indirect output ownership and reply extents.

The study reuses the existing Linux `Vectored.buffers_in` parser, which takes
both the byte array and the actual pointer provenance embedded in it.
Darwin's narrow API permits exactly two positive (nonzero) buffers, aligned
32-byte descriptor array, pairwise disjoint address spans, signed-offset
bounds, total <=64 MiB and a nonnegative signed-int descriptor. This is
deliberately smaller than Darwin's full legal API.

The source case calls the existing `World.start_call` and `fill_buffers`
on actual typed allocation identities. Native-side preparation reads the
real descriptor bytes at the AAPCS register address only with full
`all_read` rights, then requires independent `all_write` rights for both
destinations. The proof relates arbitrary descriptor snapshots with equal numeric bytes
(all 32 offsets) to address-equivalent source and native footprints,
including rejection; it does not mint source allocation identities from raw
native addresses. Native replies pass the exact sequential prefix rule
before existing Darwin `reply_memory`, so partial, EOF and errno behavior
do not silently initialize unread tails.

Remaining production work: derive full numeric-byte agreement from source
world/native RAM encoding and initialization, and integrate this list path with the
ordinary `to_system_call`/host-trap correspondence and its footprint
invariance lemmas; constrain receipt identity and preserve error/partial
behavior on that path; expose a typed source wrapper without raw pointers
escaping and qualify the final signed source image. This study's exact
concrete source/host tests are not a general compiler correctness theorem.
No arbitrary FFI/mmap support is enabled.

Run `ANTT=/path/to/antt ./check.sh`. The AnTT model checks the exact footprint
and reply arithmetic, real source/host model fixtures, and five mutation
tests. On Mac the script also uses one Rust kernel-control executable with
actual Darwin `preadv` through C ABI. It compares 1,180 complete/partial/EOF
offset cases plus two errors against the independent expected byte prefix,
unread sentinels, and unchanged descriptor position. This establishes
native OS behavior of the proposed narrow contract, not that Rattled emits
a native implementation or meets Rust speed. No runtime speedup is claimed.
