# Rejected fixed-width relative pread GOT load

Diagnostic only. `runtime.patch.gz` is **not applied**. It replaces only the
normal `_pread` libSystem wrapper's GOT-site materialization with a guarded
signed-21-bit `ADR x16,delta; LDR x16,[x16]; B` over nine NOP words. The
original 48-byte width and every other wrapper including errno handling are
unchanged. For out-of-range offsets, use exactly the old code. It doesn't
change source memory, descriptor ownership or call semantics. No raw FFI
bypass is introduced. The proof-backed candidate did not yield a performance
improvement and is deliberately not selected.

The actual ARM decoder includes separately proved raw 21-bit ADR field,
branch exclusion and reconstruction lemmas. The code proof shows full
sign-extension roundtrip and arbitrary valid ASLR base address, actual
encode/decode, exact width, valid emitted code, exact branch words,
actual ADR/LDR/B architectural transitions with the existing GOT readable
rights and full preservation of other registers, SP, flags and memory. The
existing classic path uses x17 as reserved scratch; no callers may rely on
it preserving a value. The selected proof path requires the signed range
guard and current GOT rights. Four mutations (positive/negative range
checks, wrong skip, omitted padding) were rejected.

Cold checks: actual Decode40/0/0, Runtime38/0/0, actual architectural tests
8/0/0. The GotAddress code module initially checked 15/0/0 and subsequently
21/0/0 including proof-only explicit LDR and branch encoding and linkage to
the emitted sequence; those extra declarations do not change runtime bytes.
The existing complete backend smoke module checked 89/0/0 after exposing the
unchanged classic helper in three existing proof unfoldings. The full source
build produced a signed image with zero skipped/stub functions, backend
64/0/0 and image9/0/0. Source contracts remain unproved in Stage 0.

An independent native Mach-O checker verified identical segment addresses,
section widths, `__got` contents and `_pread` indirect-slot address; the
entire `__text` differed in exactly one 48-byte window (46 actual bytes
changed). At site `0x1000049f8`, target `0x100014068`, signed displacement
63088, the new branch rejoins at `0x100004a28`. It decoded both old and new
words independently. The exact signed candidate hash was
`0c04ac60823be09d917ab810031fd370c3f19b3e051ff6646fb433fde9b60316`.
The classic comparison was the existing tile binary SHA256
`0968e6f7c6cd11107c0eae6396af8370417feff6606d97f70cc59bf3bc1a894c`.
All runs had exit37, 16,384 exact 256-byte preads, checked sample/checksum
2,088,960 and empty directories. Fifty independently randomized paired
rounds, four warmups. The retained old Rust reference uses optimized
`FileExt::read_exact_at` with the same private file/data/clock/sample.

| Variant | Median CPU ms | Median wall ms |
| --- | ---: | ---: |
| Classic tile GOT sequence | 5.933 | 5.9455 |
| Relative tile GOT sequence | 5.945 | 5.964 |
| Rust optimized scratch | 4.914 | 4.9345 |

Relative was 0.20% slower CPU, 23/50 CPU wins and 24/50 wall wins against
classic. No wins against Rust. This does not justify changing the runtime,
despite retiring nine fewer address-materialization instructions. The actual
remaining gap is more consistent with source stack/frame overhead than this
small wrapper. No separate native failure-path fixture was run because the
candidate is rejected and existing errno code is unchanged.

`check-exact.py` and `compare.py` reproduce the exact byte and native timing
checks if `gzip -dc runtime.patch.gz | git apply` is used on an isolated copy of the selected tile
revision. Never apply it to the selected runtime just to improve a synthetic
instruction count; the complete native test did not improve CPU performance.
