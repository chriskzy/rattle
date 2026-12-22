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
