# Rattle performance audit: Apple Silicon first

Starting point: [macintog’s source audit](https://macintog.github.io/rattle-ml-audit/).
Upstream source: `3237c1496bb7566637d2bacf51c67d8c984d4e56`.
Apple base: eugenebokhan’s [Rattle #3](https://github.com/anthropics/rattle/pull/3),
`04a611501dc63a54f84e3eef9fee6ba3d587b96c`. This is an experimental Stage 0
compiler, not the full self-hosted Apple port.

| Claim | What the source establishes | Next acceptance test |
|---|---|---|
| Float SIMD casts are scalarized | The [reference](../../../../docs/REFERENCE.md#vectors) documents lane-at-a-time float casts. The x86 lowering has a packed integer-cast recipe; float casts take the lane path. This does not establish a universal slowdown or relate to integer pixel averaging on Arm. | Equal rounding and exception behavior first, then generated instructions and throughput on native x86. |
| VNNI is absent | The release actually contains `vpdpbusd` in the in-tree Adler-32 assembly. Treat instruction availability as configuration-dependent, not a blanket ban. Not an Apple instruction. | Build the relevant native x86 feature configurations before proposing changes. |
| 64 GiB crashes | The heap README documents exhaustion in a particular mapping pattern around **64 GiB of address space**. Not a universal tensor-size cap; not reproduced here. | Use an isolated Linux process with a deliberately reduced mapping limit, measure mapping count and allocation outcomes. |
| FFI/GPU and subnormals | The original backend’s documented guarantee excludes foreign code. FTZ changes numerical semantics and requires its own contract. No accepted evidence here for the quoted global speed multipliers. | Add explicit foreign-call contracts or opt-in numeric semantics; do not present unverified builds as verified. |
| Mac performance | Official release is x86-64 Linux. The experimental Apple port already emits native Mach-O object code for scalar functions. | Compare the same Rattle source compiled on the same Apple base, with object verification and byte/code-size and runtime checks. |

These are limitations and feature gaps, not evidence of a motive. No Anti-Rattle code is used.

## First patch: shifted integer immediates on Apple Stage 0

Start MOVZ at the first nonzero 16-bit halfword instead of loading an
empty low halfword and fixing a higher one with MOVK. Both the instruction
decoder and the framed constant interpreter/lemma model the shift and
reject an out-of-width shift for the 32-bit form.

| M4 Max test | Apple baseline | With patch |
|---|---:|---:|
| Six exported functions, Mach-O text | 304 B | 280 B |
| Original Rattle Peg 2×2 box, instructions | 49 | 47 |
| XOR chain, 100 million calls (11 alternating paired runs) | 56.473 ms | 56.271 ms |
| Rattle Peg I420 resize only, 12 motion frames (27 samples each) | 15.919 ms | 15.754 ms |
| Native NEON control in the same resize runs | 2.050 ms | 1.997 ms |

The instruction reduction is real. The small timing shifts do not establish
a runtime win; NEON also moved during the resize runs. This does not test
an encoder or ML model end to end. Both sets of exports passed AnTT and the
same 100,002-input C comparison; the resize harness required byte equality
against NEON on every frame. XOR benchmark samples are in
[m4-max-masks.json](m4-max-masks.json). AnTT was built locally for arm64
from the pinned Apple source with Cargos

## What to optimise next

1. **Apple resize: stop crossing the C/Rattle boundary every four pixels.**
   The measurements put the patched scalar path at 15.754 ms vs 1.997 ms
   for NEON on this fixture. The bridge currently calls a scalar export
   per four output pixels (16 input pixels across two rows). First compare scalar inline, scalar
   batched per row, and native NEON against the same oracle; profiling
   separates call overhead from SIMD, instead of attributing the whole
   gap to either. The Apple bootstrap's scalar exports don't yet offer
   the pointer/memory and vector support needed for a proved row kernel.
   Keep the existing NEON production path while testing that separately.
2. **One Apple vector vertical slice.** Model only the widening, addition
   and rounded narrowing required by 2×2 averaging, then add the relevant
   load/store bounds and a row export. Compare exact bytes across tails,
   strides, odd-size handling through the caller, and both motion and
   texture. Re-run H.264 and AV1 with equal settings, content and output;
   report resize and end-to-end separately. Include a longer held-out clip.
3. **Linux x86 and ML as a separate track.** Reproduce the lane-by-lane
   cast on native AVX2; start with signed i32→f32 and compare packed and
   scalar output under the documented rounding and FP state before speed.
   Add conditions for reverse casts or exceptional values only when covered.
   Reproduce the heap issue with a bounded mapping-count test before
   changing allocation policy. Treat low precision formats, file mapping,
   foreign calls and GPU I/O as independently specified features, not a
   shared flag that switches off checks.

First boundary control, same 12 motion frames, 16 rotating repetitions,
each arm required byte equality: Rattle scalar export **15.413 ms**,
equivalent C packed arithmetic with a non-inlined call **10.168 ms**,
inlined C packed arithmetic **8.971 ms**, native NEON **1.950 ms**.
Clang's automatic vectorization was disabled for the scalar controls;
the NEON arm uses explicit intrinsics. This C proxy does not measure
a batched Rattle implementation, but shows that removing the per-group
call alone cannot explain the gap. Prioritise the vector slice rather
than assuming batching will close it.
