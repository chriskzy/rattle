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
