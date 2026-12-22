<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->
# Verified negative frame addressing (native Stage0)

The ARM64 model already supports signed imm9 unscaled loads/stores. This
change selects LDUR/STUR for negative byte depths 1..256 when the base is
a non-SP register, otherwise retaining the old address arithmetic plus
memory access. The memory rights, address equality, architectural register
and byte invariants are unchanged. The actual word-lowering backend now
uses this guarded path for frame-home loads, and the existing below
load/store helpers share it. No register promotion or memory home
elimination is claimed.

Cold AnTT checks: Decode 35, Step 66, Placed 32, A64 62 declarations;
each admitted all, zero rejected and zero holes. FrameNegatives checks
the lower and upper signed-offset boundaries, out-of-range depth, SP base
and zero-depth fallback (7 admitted, 0 rejected/holes). The existing
Stage0 runtime proof checked 64 declarations and the exact native image
checked 9 (zero rejected and holes). Zero skipped functions, zero
uncompiled stubs; ad-hoc signature verified. Source benchmark checksum
exit code 37. The Stage0 source-to-MIR boundary remains unproved.

## Native matched source evidence (22 December 2026)

Source: source-cast-benchmark/scalar.rt with the identical core and
scalar intrinsic declarations from its signed baseline, at baseline
commit f242da4c3. Four scalar casts per loop iteration, one million
iterations. The candidate also uses four UCVTF. The smallest backward
branch containing all four casts has the following static code:

| | Baseline | Candidate |
| --- | ---: | ---: |
| instructions | 916 | 888 |
| memory ops | 461 | 461 |
| FP-address SUB | 413 | 385 |
| LDUR/STUR | 0 | 28 |

That is 28 fewer instructions (3.06%) with no change to memory access
count. System load was elevated during this build, so no speed claim is
made from it. Run a quiet, rotating matched native benchmark separately.

Reproduce baseline/candidate by building the identical scalar fixture
with source-cast-benchmark/run.sh --try-scalar at the two source revisions;
retain the disassembly from each and run count-hot-loop.py on them.
The original stage0 native proof invocation uses Bash 5 + GNU tools
and the ANTT release executable. The next higher-impact work is passing
frame-size/SP invariants through local word/command lowering to use
scaled SP-relative addressing over the whole frame; pointer-home
forwarding is a distinct optimization requiring alias/escape proof.
