# Owned reusable file-read scratch on Apple

The private frozen-file owner already supports acquiring an anonymous-copy
Snapshot for a positive aligned read-only request. `ReadOnlyRequest.copy_into`
now accepts a caller-owned fixed array and exact request-relative offset. It
validates a positive extent, subtractive bounds and signed pread offsets,
then advances on positive short reads no larger than the submitted count.
It does not expose a descriptor or file pointer and cannot acquire a mapping.
A rejected range leaves the buffer unchanged; a failed syscall may have
modified a prefix, and only success certifies all requested bytes. This API
requires the ordinary exclusive mutable array borrow and existing private
file ownership contract. Apple Stage 0 checks backend and exact linked image,
but does not prove source borrows or contracts (`--unproved`).

`ScratchRead.antt` separately establishes arithmetic guards, file-relative
and array-relative bounds, capped chunks, signed offsets, pointer addition
under a valid borrowed allocation, strict progress, and a byte-level prefix
preservation/extension contract conditional on correct `pread`. The typed
adapter uses the existing `FileBacked` request shape. 26 declarations
admitted, zero rejected or holes. Four adversarial changes (remove range
check, allow oversized reply, allow zero progress, write outside chunk) are
rejected at the named proof. The native provider and check-built script
confirm actual caller scratch MIR (one `pread` effect, existing pointer
provenance, no map/unmap) and separate allocation-copy MIR. This proves useful
boundary properties, not a general MIR/native file-map/lifetime refinement.
Reserved MIR tag 28 remains unsupported on all ordinary targets.

## Matched native benchmark on an M4 Max Mac Studio

Signed Rattle Stage 0 program, same file owner and source binary for both
Rattle variants, 16,384 exact 256-byte reads (4 MiB copied per variant) and
one checked sample per read. The baseline allocates/releases a fresh Snapshot
per read; scratch reuses one caller array. Independent optimized Rust std
`FileExt::read_exact_at` uses the same data, same pattern and sampling,
private unlinked read-only file, one reused scratch buffer, and identical CPU
and monotonic clock calls. File creation and descriptor teardown are outside
measured intervals. Every row checks the same checksum 2,088,960 and an
empty test directory at exit. No forced memory eviction or artificially slow
Rust control. Four warmup rounds followed by 25 randomized paired rounds.
Concurrency on the development machine means only workload-scoped results.

| Variant | Median CPU ms | Median wall ms |
| --- | ---: | ---: |
| Allocating Rattle snapshot | 54.667 | 55.253 |
| Rattle caller scratch | 7.733 | 7.814 |
| Rust optimized pread scratch | 5.232 | 5.298 |

Caller scratch cuts median CPU time by 85.85% (7.07x throughput relative to
allocating Rattle; 25/25 CPU and wall wins). It still uses 47.8% more CPU time
than the matched Rust variant and wins 0/25 there. It is a copied read, not
zero-copy mmap, and says nothing about general Rust/compiler superiority,
full ML throughput, cold file I/O or unverified unsafe foreign calls.

Both the source test and benchmark had zero skips/stubs, backend 64 admitted,
0 rejected/holes, image 9 admitted, 0 rejected/holes, signed and passed
native exit 37. Unit binary SHA256:
`63057f646fd0da15c2b89f60ba3e0265639bd2da01036803cea948e03b21d01d`.
Benchmark binary SHA256:
`5df5d0ea63c60a5d69336c835281090794f47564bce6414393ddba6075bb598b`.
Rust binary SHA256:
`c41d47472530365c7fda5aa13b883e1abeb2f25dcd28f907092dce5137466233`.
The checked raw paired runs are in `measurements.json`.

## Reproduce

Follow the Apple instructions in `reference/stage0/README.md` (Bash 5,
GNU coreutils and sed, and absolute built `ANTT`); from `rattle/`:

```sh
fixture=reference/stage0/tests/macos-frozen-scratch-bench
out=$(mktemp -d)
cp bootstrap/apple/core.rt "$out/core.rt"
cp "$fixture/main.rt" "$out/main.rt"
printf 'core core.rt\napp main.rt core\n' >"$out/crates"
touch "$out/skips" "$out/stubs"
WORK="$out/work" SKIPPED="$out/skips" UNCOMPILED="$out/stubs" \
  reference/stage0/stage0.sh --unproved --target macos "$out/crates" "$out/program"
test ! -s "$out/work/macos/skipped" && test ! -s "$out/work/macos/stubs"
codesign --verify --strict "$out/program"
rustc --edition=2024 -C opt-level=3 -C target-cpu=native \
  "$fixture/reference.rs" -o "$out/reference"
python3 "$fixture/run.py" --rattle "$out/program" --rust "$out/reference" --out "$out/measurements.json"
"$fixture/check-proof.sh"
```

## Two refinements: direct first read and owned validated tile

The common complete pread now uses the borrowed array pointer directly,
returning only when a positive exact reply equals the entire submitted
range. A positive short reply continues via the original provenance-preserving
loop. `ReadOnlyTile<N>` additionally moves the private owning request into a
non-copy fixed-size checked subrange, so repeated calls can avoid duplicate
range checks and return scalar status (0 only means exactly N bytes read).
Construction rejects zero, out-of-bounds and >64 MiB sizes, returning the
untouched owning request on failure. Mutably borrowed caller storage is still
required and partial kernel failure still does not certify exact completion.
The owner can be recovered with `into_request`; no raw fd escapes. These
are safe API shapes under the source ownership assumptions, not a proof of
Stage 0 source borrows or general foreign mapping.

`ScratchRead.antt` now has 35 accepted declarations, 0 rejected/holes;
it additionally proves the first direct completion agrees with the old
loop's first step, and the private typed tile invariant supplies safe signed
file offsets and unclamped exact or remaining chunk sizes. Five mutations
are rejected, including accepting a full reply even when the first submitted
chunk is shorter. The final native fixture uses an actual 16,400-byte private
file, `prepare_map(16384,16)`, rejects an out-of-range fixed subrange without
losing the owner, samples the last five bytes of the partial page, reuses its
scratch, returns the owned request, reads a distinct subrange and releases the
file. Native code still uses pread; final unit MIR has distinct two-site
scratch and tile read paths, both with no map/unmap or exposed provenance.

Fresh 25 paired randomized rounds (first refinement, `fast-measurements.json`):

| Variant | Median CPU ms | Median wall ms |
| --- | ---: | ---: |
| Allocating snapshot | 51.112 | 62.435 |
| Original scratch | 8.434 | 10.166 |
| Direct first read | 7.621 | 8.556 |
| Optimized Rust scratch | 5.580 | 6.521 |

Direct first read reduced CPU by 9.64% vs original scratch, 20/25 CPU wins.
It used 36.6% more CPU than Rust, zero CPU wins.

Separately seeded fresh 25 paired randomized five-way rounds (second
refinement, `tile-measurements.json`), same 16,384 × 256 bytes and checked
samples/checksums as the initial experiment:

| Variant | Median CPU ms | Median wall ms |
| --- | ---: | ---: |
| Allocating snapshot | 54.810 | 68.589 |
| Original scratch | 7.601 | 9.251 |
| Direct first read | 7.139 | 10.216 |
| Prevalidated owned tile | 6.118 | 7.283 |
| Optimized Rust scratch | 5.024 | 6.054 |

Tile reduces CPU by 14.3% relative to direct first read and 19.5% compared
with original scratch (24/25 CPU wins against each). Tile remains 21.8%
more CPU-intensive than Rust and has 0/25 CPU wins against it. Wall timings
are confounded by concurrent compilation: direct first read's median wall
time regressed versus original scratch in this run. Tile wins 20/25 against
original scratch, 19/25 against direct first read and 7/25 against Rust in
wall time, but CPU and wall medians still trail Rust. No general performance
or zero-copy mmap conclusion.

The direct and tile benchmark binaries and the final unit were signed,
with zero skips/stubs and backend64/0/0 and image9/0/0. Final native unit
exited 37, empty directory, SHA256
`b8307cec1ef44eb2d36ede1111a234408f7c95d6b96d1c2fbc0cbbb462bc2b11`.
Direct-first benchmark SHA256
`a00a80dd1ee36a0b1d72b39a3d842131e377d3a026b7b5603b691444910ba76a`;
owned-tile benchmark SHA256
`0968e6f7c6cd11107c0eae6396af8370417feff6606d97f70cc59bf3bc1a894c`.
To reproduce the comparison, retain the original scratch executable from
the preceding revision; build the current core with `main.rt` for direct
first-read/allocating snapshot and with `tile.rt` in a separate work directory
for the tile. `compare.py --rattle OLD --fast FAST --tile TILE --rust RUST
--out RESULTS` uses all available binary variants; timing values depend on
system load. The original baseline and fast-pass source were measured before
the unused tile type was added, so their native file hashes need not match a
new full-core build.
