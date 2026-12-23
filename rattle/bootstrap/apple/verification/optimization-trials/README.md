# Three controlled optimization trials

These are opt-in experiments in the fork, not new compiler defaults.
There is no change to Rattle's proof boundary or Linux allocator policy.

## A. Apple M4 Max: checked NEON row prototype

A box sum is two unsigned byte-pair sums. Each lies in 0..510, their
sum fits in a 16-bit lane, and rounded narrowing by two cannot exceed 255.
The two-vector loop does 16 output pixels at once, then takes an eight-pixel
vector or scalar tail. The checked wrapper validates strides, the
exact used spans and nonoverlap before entering the loop. The caller must
supply actual objects at least as large as the capacities. Odd final rows
and columns are not read; they are dropped by the stated floor-half policy.

| 12 decoded frames | Stock loop | Fused operation only | Two-vector unroll |
|---|---:|---:|---:|
| Motion | 2.5430 ms | 2.5375 ms | **2.0435 ms** |
| Texture | 2.6015 ms | 2.5800 ms | **2.0645 ms** |

30 rotating runs per fixture. Against the simple NEON loop, elapsed time
fell 19.6–20.6%; the fused intrinsic alone was essentially tied (Clang
also fused the baseline in places). All frames matched byte for byte.
Every possible pair of pair sums was tested in each of eight lanes
(2,088,968 checks), with an independent scalar oracle, plus 2,860
shape/stride pairs, short-span/overlap rejection and an ASan/UBSan run.
This verifies tested behavior and arithmetic, not a Rattle proof of
the NEON instructions or C memory accesses.

The same unroll was then applied to the previous fixed-size Rattle Peg
C pipeline, with the same input, threads and encoders, seven rotating
pairs per codec and clip, byte-identical encoded streams in all four cases:

| Pipeline | Stock | Unrolled |
|---|---:|---:|
| H.264 motion | 254.420 ms | 255.330 ms |
| H.264 texture | 423.249 ms | 424.080 ms |
| AV1 motion | 198.002 ms | 198.411 ms |
| AV1 texture | 292.886 ms | 292.564 ms |

No end-to-end win here. Keep the existing pipeline default.

```sh
cd apple
xcrun clang -O3 -mcpu=apple-m4 -fno-vectorize -fno-slp-vectorize -Wall -Wextra -Werror neon_rows.c -o neon
./neon
xcrun clang -O2 -g -fsanitize=address,undefined -fno-omit-frame-pointer neon_rows.c -o neon-sanitize
./neon-sanitize
ffmpeg -v error -i fixture-4k-i420.mp4 -frames:v 12 -an -pix_fmt yuv420p -f rawvideo - | ./neon --bench
```

The original two compressed inputs were FFmpeg 8.0.1 60-frame
`testsrc2=size=3840x2160:rate=30` 4K clips, x264 ultrafast CRF 18,
four encode threads, I420. The texture arm added
`noise=alls=7:allf=t+u:all_seed=3155`. Receipt hashes are in
[transcode.json](apple/transcode.json); [peg-loop.patch](apple/peg-loop.patch)
is the exact loop delta for the previous benchmark C driver.

## B. Linux x86: signed i32→f32 AVX2

On AMD EPYC 9V74 (native x86 ISA, cloud VM; GCC 14.2), pinned to one
allowed vCPU, this isolated conversion was **8×** faster than deliberately
non-vectorized scalar for 2,048 values and **1.7×** faster for 4,194,304
values. Explicit AVX2 did not reliably beat GCC auto-vectorization,
which emits the same packed instruction.

Verified 3,199,644 bit comparisons against an independent integer oracle,
four MXCSR rounding modes, matching exact/inexact status, offsets and
tails. A deliberately changed input lane was rejected. The largest
input/output working set is 32 MiB. [Source](avx2/trial.c),
[verified rerun](avx2/results-verified.txt). This is not a Rattle backend
benchmark. Next gate: implement the one packed lowering in the compiler
and prove its semantics before making it a default.

```sh
cd avx2
gcc -O3 -mavx2 -frounding-math -Wall -Wextra -Werror trial.c -o trial
./trial
```

Run only on a native AVX2-capable x86 Linux host.

## C. Linux scratch allocation

On the same CPU model, a 12,441,600-byte write-all I420 scratch workload
plus 17 initialized padding bytes went from **3.361 to 0.639 ms** median
against a deliberately fresh anonymous map per frame. Median minor faults
went from **3,038 to zero**. Across three runs paired median reductions
were 79.5–81.1% vs fresh maps, but +4.2%, −3.6% and +7.9% vs warm libc
malloc/free. That is a fresh-page win, not evidence of a general allocator win.

For the sparse workload that needs zero elsewhere, retaining and clearing
the scratch raised isolated peak RSS from roughly 13 to 24 MiB and
was slower in two of three runs. Reserving once showed no large,
repeatable advantage over repeated growth in the tested case. Keep
demand-zero for sparse buffers and only adopt reuse at fully overwritten
call sites with proven initialization and no in-flight references.

This is a Linux C proxy, not the Rattle heap. Each output and its padding
were checked; deliberate missing pad-store and missing sparse clear each
failed the test. [Exact commands and data dictionary](allocation/README.txt).
