# Current integrated compiler frame alias qualification

Locked baseline a6dfe932328261c8e886285b123a12c29c66cefa; candidate
fb5f86876649c7ba01cc393c4d196b8f1d1c0845. Candidate includes scoped
storage direct home lowering and a typed immutable pointer-home alias,
not the unqualified wider nested/branch experiments.

Each of six test sources and its core are byte-identical across candidate
and parent. All 12 independent native source images passed their full
Image check (9 admitted, zero rejected, zero holes), signature verification,
empty skip/stub lists, checksum exit 37. Scalar8 verified all eight
SCVTF/UCVTF width/sign forms; FMA both explicit FMADD s/d. Control was
checked cold (79 declarations, no rejects or holes). Raw disassembly hot
loop counts are in matched-counts.json. Receipt hashes refer to the
source-built signed binaries, not injected assembly.

Independent repeated interleaved native subprocess CPU paired median
changes, 30 pairs per workload per repetition (negative is improvement):

| Fixture | First | Repeat |
| --- | ---: | ---: |
| Raw | -3.52% | -3.51% |
| Packed identity | -5.31% | -5.18% |
| Packed cast | -2.22% | -2.34% |
| Scalar cast | -5.12% | -5.41% |
| Eight scalar cast forms | -6.63% | -8.13% |
| Explicit FMA | -10.09% | -9.62% |

All 360 paired CPU comparisons and all 360 wall comparisons favored
the candidate, and all median bootstrap intervals excluded zero.
Machine load 11.65→11.11→9.60 on 16-core Mac during timings.
No benchmark timings from other compiled workloads are inferred.
The candidate is still much slower than Rust on the earlier full scalar
cast workload even after these gains. Do not claim whole-compiler parity.
