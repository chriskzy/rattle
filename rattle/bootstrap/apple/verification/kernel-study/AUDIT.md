# Rattle maths, kernels and allocator audit

Rattle is a systems compiler and verifier. The workloads here are an
Apple Silicon I420 resize bridge (4K→1080p), and future SIMD and large scratch
buffers in the original x86-64 Linux compiler. I inspected those lowering,
runtime and heap paths, not every proof or every reported claim.

**Source pins:** upstream [3237c149](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56);
Apple Stage 0 [04a61150](https://github.com/eugenebokhan/rattle/tree/04a611501dc63a54f84e3eef9fee6ba3d587b96c)
plus our verified shifted-MOVZ [defaf23b](https://github.com/chriskzy/rattle/commit/defaf23b0eaa15e377949e57e4b1d86c8826cc3b).

## Measured: change the algorithm, not just the instruction encoding

A 2×2 box sums four bytes and rounds half-up. The intermediate sums
fit within their 16-bit lanes, so there is no inter-lane carry. The
original Rattle code packs the four result bytes separately. The candidate
packs adjacent pairs, then joins the two pairs. This cuts the emitted
function from **47 to 42 instructions** without changing its ABI.

| 12 decoded frames, resize only | Old Rattle | Two-stage Rattle | Native NEON |
|---|---:|---:|---:|
| 4K synthetic motion | 15.440 ms | **13.852 ms (10.3% less)** | 1.986 ms |
| 4K synthetic texture | 15.487 ms | **13.928 ms (10.1% less)** | 1.941 ms |

Both functions compiled with AnTT checking the emitted Mach-O. Both matched
the independent scalar oracle on 100,002 pairs. All 12 output frames per
fixture matched the NEON control byte for byte, including chroma. Times
are medians of 16 rotating rounds per fixture on M4 Max with preloaded 4K
I420 frames. Four arms: NEON, original Rattle, compact Rattle and Clang
scalar inline (automatic vectorization disabled). No decoder or encoder is
timed; this does **not** establish a transcoder speedup. NEON remains about
7× faster in this setup. Samples: [motion](m4-max-motion.csv), [texture](m4-max-texture.csv).

Rerun the correctness check from the repository root on macOS after
building AnTT (see [Apple bootstrap](../../../../README.md#apple-bootstrap)):

```sh
w=rattle/bootstrap/apple/verification/kernel-study
out=$(mktemp -d)
rattle/bootstrap/apple/build.sh --object macos "$w/compaction.rt" "$out/compaction.o"
xcrun clang -O3 -Wall -Wextra -Werror "$w/check-pixels.c" "$out/compaction.o" -o "$out/check"
"$out/check"
otool -tvV "$out/compaction.o"
```

## Math and kernels, in priority order

1. **Apple ABI and memory operations block a real vector kernel.** Two
   minimal Stage 0 builds (exported f32 add, exported pointer read) were
   refused: expected integer/bool arguments and scalar/unit result.
   [Kind selection](../../src/Word.antt#L66-L78) and
   [Apple limits](../../../../README.md#c-and-swift) confirm the boundary.
   Separate C controls on the motion fixture gave 10.168 ms with the
   scalar call and 8.971 ms with it inlined, versus 1.950 ms NEON.
   Skip a general allocator or FFI rewrite: specify a bounded row
   load/store and the smallest integer NEON sequence the box needs, keeping
   the reference scalar tail. Verify alignment, non-aliasing, padding,
   odd dimensions at the caller, and rounding before benchmarking end-to-end.
2. **Apple constant shifts cost an instruction and a scratch register.**
   [Operands](../../src/Scalar.antt#L336-L350) materialize constants into
   registers and [shift emission](../../src/Scalar.antt#L518-L530)
   chooses a register shift even for known amounts in the compiled box.
   Add a verified immediate form for in-range unsigned 32/64-bit shifts
   first. Preserve strict vs wrapping behavior, leave runtime shift
   amounts alone and prove that 0/1/width−1 and out-of-range cases retain
   their original semantics. Only extend to bitmask immediates if emitted
   code and measured pressure justify it.
3. **Linux x86 casts are the clearest math gap, not all SIMD.**
   [Vector dispatch](https://github.com/anthropics/rattle/blob/3237c149/rattle/compiler/backend/codegen/optimizing/lowering/src/vector.rt#L269-L282)
   already tries packed integer and float recipes. Packed f32/f64 arithmetic
   and fused multiply-add exist, but cross float/int casts take
   [the lane path](https://github.com/anthropics/rattle/blob/3237c149/rattle/compiler/backend/codegen/optimizing/lowering/src/vector/lanes.rt#L237-L243).
   Start with signed i32x8→f32x8 under the existing rounding/FP-state
   contract. Require identical bits around ±2²⁴ and INT_MIN/MAX, inspect
   emitted code for a packed conversion and stack traffic, then benchmark
   on native AVX2. Do not infer a universal stack spill from scalarization.
4. **Low-precision formats and CPU feature selection are separate work.**
   [MIR float types](https://github.com/anthropics/rattle/blob/3237c149/rattle/compiler/mir/src/ty.rt#L56-L75)
   don't model BF16/FP8. Prototype BF16 with explicit packed bits and a
   defined conversion contract before changing the type system; test ties,
   signed zero, subnormals, infinity and NaNs. VNNI is not globally absent:
   the [in-tree Adler-32 kernel](https://github.com/anthropics/rattle/blob/3237c149/rattle/third_party/adler2/checksum/src/lib.rt#L51-L90)
   uses it under a CPU feature profile. Use a checked profile/fallback,
   not force-enabling opcodes or changing FP modes. Constant integer
   division [already has vector transforms](https://github.com/anthropics/rattle/blob/3237c149/rattle/compiler/backend/codegen/optimizing/passes/vector/src/rows/divided.rt#L30-L102);
   inspect remaining dynamic divisors and supported shapes instead of
   reimplementing strength reduction.

## Linux heap: source-confirmed paths, not Mac timing

1. **Don't allocate fresh zeroed 4K scratch each frame.**
   [Allocation selection](https://github.com/anthropics/rattle/blob/3237c149/rattle/library/heap/src/alloc.rt#L139-L157)
   uses a fresh mapping for the relevant >4 MiB zeroed buffers. A 4K I420
   frame is 12,441,600 B. Use one reusable buffer per persistent worker
   if every live byte is overwritten. Compare p95 frame time, minor
   faults, peak RSS and mmap count; test tails/padding for stale reads.
   If the caller needs zeroes, measure fresh demand-zero against explicit clearing.
2. **Reserve expected capacity before touching the allocator.**
   [Large growth](https://github.com/anthropics/rattle/blob/3237c149/rattle/library/heap/src/alloc/growing.rt#L26-L104)
   can copy the old allocation into a cached destination before trying
   remap; shrinking below one quarter can relocate. Compare pre-reserve
   and reuse first. If growth copies still dominate, test remap-first on
   large page-aligned blocks and preserve alignment, bytes and failure behavior.
3. **Reproduce mapping fragmentation without consuming 64 GiB.**
   [Linux page advice](https://github.com/anthropics/rattle/blob/3237c149/rattle/compiler/backend/runtime/src/pages.rt#L48-L95)
   is derived from size. From a cold cache, alternate ordinary and zeroed
   allocations of 2 MiB − 4 KiB at alignment 64 and hold 64 pairs:
   predicted mappings are 2 MiB and 2 MiB + 4 KiB with opposite advice.
   Inspect mmap/madvise and VMAs first. The documented ~64 GiB case is
   an address-space pattern, not a universal tensor limit. Any uniform
   scratch policy should be explicit and workload-scoped, not a host change.
4. **Separate a useful cache from idle retention.** The mapped
   [cache](https://github.com/anthropics/rattle/blob/3237c149/rattle/library/heap/src/alloc/kept.rt#L14-L98)
   searches using atomic take/reinsert and can retain hundreds of MiB;
   thread-local retained blocks can pin pages. Check persistent workers
   and trim/release at idle boundaries before reducing caches. Measure
   cache hits, warm-up costs, RSS after idle and cross-thread contention.
   Cold alignment retries and discard-before-unmap are intentional
   tradeoffs; change neither on static inspection alone.

The audit identifies design limits and optimization opportunities. It does not
establish deliberate slowdown. No Linux heap experiments, native x86 timings,
GPU work, or new proof assumptions were used for the measured Apple result.
