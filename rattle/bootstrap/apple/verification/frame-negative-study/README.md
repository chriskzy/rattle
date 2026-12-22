# Negative frame addressing: retained research, not enabled

Historical proof/implementation: commit 21d1e32d8 (source candidate
217f879369b5c6146d400e3c4c8da231b7de2af1); reverted from the default in
23da71217 because shorter generated code did not improve measured performance.

Verified LDUR/STUR selection replaces 28 FP-address SUB instructions in the
same 4M-cast hot loop (916→888 instructions; 461 memory operations unchanged).
Both native signed executables returned identical independently checked value
37. Existing optimized Rust scalar and NEON controls used the same workload.
Two 15-round matched launch experiments rotate order; the second reverses
alternate rotations. Each records child user+system CPU and wall time.

| Series | Baseline CPU ms | Candidate CPU ms | Baseline wall ms | Candidate wall ms |
| --- | ---: | ---: | ---: | ---: |
| First | 105.526 | 106.347 | 106.817 | 107.965 |
| Repeat | 107.095 | 108.108 | 108.594 | 109.376 |

The native source prototype did not demonstrate a performance gain. Raw
sample receipts accompany this note. Keep the correct ISA proof and source
candidate in historical Git commits, not as an unqualified default. Further
frame-aware SP-scaled selection and pointer-home forwarding must independently
beat the original source control, not simply reduce instruction count.

## Scaled SP store follow-up

The separate verified native candidate (isolated history d08bb5939 and
b5c94103c) combined the prior negative-address selection with bounded
SP-relative stores. Matched hot-loop instructions fell from 916 to 868,
with the same 461 memory operations and exit checks. Two rotated trials
at reduced machine load:

| Series | Original CPU ms | Combined CPU ms | Original wall ms | Combined wall ms |
| --- | ---: | ---: | ---: | ---: |
| First | 103.525 | 103.180 | 104.900 | 104.837 |
| Repeat | 104.395 | 103.781 | 105.911 | 105.168 |

The measured CPU gain is only 0.33%/0.59% and is not a representative
overall compiler improvement. The LDUR-only arm remained slower in both
series. Keep both compiler-selection changes out of the default pending
isolated SP-only and broader frame-load/copy tests. The native compiler
loop remains far behind the Rust controls (raw receipts included).
