<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Frame-address lowering (isolated feasibility study)

**Not enabled in production or Stage0.** The existing ARM64 reference backend
allocates stack homes for locals. A large fraction of the measured time is
repeated `SUB xN,x29,depth` followed by load/store at that address. The
continuation invariant fixes `SP + plan.size + temporary_bytes = FP`. For
in-bounds, aligned homes, a scaled SP-relative access can address the same
bytes directly. Call setup can temporarily change SP; this transform must
never be selected there without establishing the corresponding invariant.

We first tested disjoint, isolated copies of three previously proof-checked
source-generated leaf binaries, using the exact source/inputs and checksum.
`probe.py` transforms only recognized scalar load/store forms within a basic
block where an address register is overwritten before any other use; it
replaces the redundant SUB with NOP and re-signs the disposable copy.
`compact.py` additionally compacts those removed instructions within the leaf,
adjusts recognized intra-leaf branch displacements, and pads before the
unchanged epilogue. These are empirical prototypes, **not formally verified
binary rewrite tools**. The signed originals remain untouched. A patched
binary's ad-hoc signature is not a semantic proof. Both scripts abort for
unhandled branch/encoding assumptions; they are not for arbitrary programs.

M4 Max, macOS, 22 December 2026. Eighteen rotated launches per executable,
first three discarded; all checked checksum exit 37. Wall time includes
launch overhead. First NOP-only pass (90 timed checks): raw −12.37%, identity
−11.73%, cast −7.80%. Second pass (135 timed checks) with compaction:

| Loop | Original median (ms) | NOP (ms) | Compact (ms) | Compact reduction | SUBs removed |
|---|---:|---:|---:|---:|---:|
| Raw | 82.657 | 72.053 | 72.770 | 11.96% | 300 |
| Packed identity | 130.354 | 116.774 | 116.778 | 10.42% | 438 |
| Packed cast | 165.262 | 151.422 | 150.473 | 8.95% | 492 |

Fresh checked-in runner rebuilt all three originals (9 declarations each, no rejects or holes; zero skips/stubs), ran 135 additional timed checks, and reproduced compact reductions of 10.55%, 10.65% and 9.06% respectively. See [fresh-timing.json](fresh-timing.json).

Compaction adds little over addressing itself; neither closes the roughly
50x cast gap to Rust. Absolute medians vary with system load; compare within
runs. The raw/identity programs check their own fixed checksum, not a general
symbolic equivalence or per-element proof. See raw JSON and instruction counts.

The new `RattleMiniArm64.FrameOffsets` candidate is not invoked by the backend.
The associated `RattleMiniArm64Proof.FrameOffsets` proves the arithmetic from
`IsOrdered.has_frame`, `HasRegisters.sp` and `.fp`; equivalence to the existing
modular frame address; in-frame bounds and scaled-immediate eligibility; and
that the selected `load_at`/`store_at` emit the corresponding direct instruction.
The direct load/store execution wrappers reuse the existing instruction proofs while retaining memory rights and SP alignment. All four guard-deletion mutants reject their corresponding counterexamples. Complete command
placement, liveness, aliasing, continuations, use during call setup and actual
compiler integration still need proof before promotion.

Run `check.sh` with ANTT built. `run.sh` builds fresh original source baselines,
then tests only throwaway modified copies. Use Bash 5 and the existing Stage0
native build tool prerequisites; it can take several minutes. The existing
Stage0 source-to-MIR boundary remains unproved. Do not claim full optimizing
compiler performance or use patched images as release binaries.
