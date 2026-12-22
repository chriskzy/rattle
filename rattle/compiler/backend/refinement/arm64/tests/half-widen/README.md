# Native binary16 storage widening on Apple ARM64

Adds the missing scalar FCVT S,H and vector FCVTL / FCVTL2 (four binary16
storage lanes per instruction). This is an instruction-model capability, not
an FP16 MIR arithmetic type, general source-level lowering, or GPU/FFI proof.
The architectural state lemmas in HalfWiden prove the default-FPCR transition,
preservation of all unrelated architectural registers/memory, and rejection of
nondefault FPCR. Widening preserves all finite values, infinities, signed zeros,
and subnormals exactly. NaNs retain sign and payload, quiet signalling inputs,
and OR IOC into existing FPSR. Nondefault control modes are outside this proof.

Run `ANTT=/path/to/antt OUT=/new/folder ./check.sh`. Actual .long words are
obtained from the checked AnTT encoder, not a separately handwritten kernel.
Both the scalar and packed leaf round-trip through the decoder. The native
fixture differentially checks all 65,536 encodings, each of the 8 vector lane
positions with one varied input, exact output words and sticky FPSR on every
call. Default-NaN mode is a negative hardware control; its output differs
and the proof does not admit it. Rust bit arithmetic and Rust inline-assembly
NEON controls are built with native target flags. The latter emits identical
six instructions to the checked vector leaf.

Historical baseline optionally supplied via `HISTORICAL_SOURCE_OBJECT`:
object SHA256 a0ebe81e12bd1d11e060bf64b8023ff82c1b0a115776eee3ae0786d01f51c99b,
from Dec21's independently checked (3/0/0) six-export scalar split source.
The old source and current checked-in fixture differ only by SPDX comment.
An attempted fresh build of the split fixture with the current parent
349a1956d object compiler produced NoProofFound (2 declarations admitted, 1
rejected); this historical comparison is explicitly *not* a current source
compilation claim. The native verification is independent of this optional
baseline and by default runs without it.

Measured single-thread M4 Max, 65,536 permuted full-domain inputs, 64 repeats
per trial, 15 rotating rounds per variant, C caller and matched output arrays.
Raw measurements in native-m4.csv retain contention spikes rather than removing
them. Medians in ns/value:

| Variant | Median |
|---|---:|
| Historical verified scalar source plus C dispatch | 2.101501 |
| Native scalar FCVT | 0.910302 |
| Native vector FCVTL/FCVTL2 | 0.113964 |
| Rust scalar bit arithmetic | 1.457930 |
| Rust vector inline assembly | 0.108441 |

Native scalar takes 56.7% less median time than historical scalar dispatcher.
Native vector is 18.44x faster than historical scalar dispatch and 7.99x
faster than one-value native leaf calls; the vector handles 8 values per call
so these numbers are workload-specific, not pure instruction latency.
Against matched native Rust NEON, Rattle and Rust have the very same
instruction sequence, a ~5% measured difference in this noisy run, no claim
of superiority. All 8,585,216 value comparisons passed plus native FPSR
checks (including historical-source outputs). No compiler proof/gate caps
were changed. Native conversion must be integrated with checked source
storage-typing/ABI/continuation before a source-level optimization claim.
