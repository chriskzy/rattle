# Apple backend repeated-proof cache measurement

The existing Mac signed-executable CDHash identity is enabled by a
checker built after the Darwin cache implementation. An older pre-port
binary on Mac reported missing /proc/self/exe and did not cache results;
this was not a compiler/source performance difference. Use the current
signed checker, an explicit scratch cache and a stable toolchain for each
Stage0 WORK. Do not swap executables mid-run.

The independent existing native cache smoke passed: actual signed-copy
identity reuse, changed signature invalidation, stale transitive proof
rejection, seven artifact files. For the current root Apple native
backend proof (Entering.antt, 64 declarations admitted, zero rejected
or holes, all four runs):

| Mode | seconds |
|---|---:|
| cold, --no-cache | 32.557 |
| new cache fill | 40.165 |
| warm | 0.508 |
| warm repeat | 0.444 |

This is a repeated **unchanged proof** speedup (64–73× against the cold
check), not a full compiler or runtime execution speedup. First fill
costs additional time and local disk space; changed proof inputs and a
new signed checker require fresh qualification. Keep final changed
proofs and exact image validation cold where required. The cache does not
make unproved source compiler or skipped/stub paths acceptable.

Reproduce with a cache-enabled signed checker:
```
python3 antt/verification/macos-cache/check.py /path/to/antt
python3 antt/verification/macos-cache/measure_backend.py /path/to/antt
```

## Full source compile, same binary (separate control)

Three complete native Stage0 runs of the exact same controlled small source
(`fn main() -> u8 { 37 }`) and current Apple core, fresh separate WORK
directories, signed cache-enabled checker, JOBS=2 and one private shared cache.
Each check had no skipped/stub functions, backend64/0/0, cold image9/0/0 and
signed actual native exit37. All three signed image SHA256 values were
identical (e807f26b9e01588d876204bb69341a4963d758219bb54a11bb73bb4c5a7f9349).

| Run | Wall seconds | Child CPU seconds |
|---|---:|---:|
| Empty cache fill | 145.320 | 315.166 |
| Warm fresh WORK | 80.027 | 165.215 |
| Warm repeat fresh WORK | 76.295 | 156.538 |

This observed 45–47% wall-time reduction (1.82–1.90×) and 48–50% lower
child CPU for repeated **small native source builds**, not a full
compiler/self-host benchmark. Cold cache fill includes artifact writes,
and fresh WORK generation and cold image checking still cost time.
Concurrent host workload was not fixed, so report separately from the
same-checker backend proof timing. Reuse applies only where the
content/signature cache identity actually matches, not changed proofs.
