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
