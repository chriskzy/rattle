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
