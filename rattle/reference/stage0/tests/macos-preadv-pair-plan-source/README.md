# Prevalidated owning positional-pair plan

The same bounded native pair operation previously validated every fixed
generic size/shape on each call, traversing a 1,680-byte request wrapper,
632-byte owner wrapper and 2,536-byte generic preadv helper (4,848 static
bytes across three bodies, not all dynamically executed). This new owned
`ReadOnlyPairPlan<A,B>` moves the private immutable request, checks both
positive sizes, aggregate cap and signed extent once, and keeps the last
admissible start. Its per-call method checks only the changing relative
offset, constructs the same typed pair descriptor and invokes actual
Darwin preadv. Neither pointers nor a retained descriptor alias escape.
Two separate mutable array references are still required. The source
returns an actual byte count or error and exposes no partial success as
two complete buffers; a refused start leaves both arrays untouched.

The independent AnTT model (fixture-local to avoid invalidating the
backend proof library) proves source numeric guard, owned request
extent, exact last start, total cap and signed bound, with 15 declarations
and four rejected mutations. The exact source fixture tests invalid
zero/oversize plans returning the original owner, real last-range
read, one-byte-past rejection with sentinels, plus earlier complete/
partial/EOF/errno controls from the original pair fixture. The first
heavy build was killed during backend proof loading (exit 137; no
published image); the arithmetic module was then moved out of the
production proof-library import graph, not weakened, and a fresh
JOBS=1 build reused its already checked backend. Final backend64/0/0,
linked image9/0/0, zero skips/stubs, strict codesign, matching checksum
4,177,920 and clean exit 37. Exact signed artifact SHA256:
`d9b1d65f2a8fd850e58af4cfc537cd08faf41d4621ffe9e902c4d32b63150458`.
As elsewhere, --unproved mini source contracts are not a full source
proof or complete compiler/runtime parity claim.

Run `ANTT=/path/to/antt ./check-proof.sh`; build the exact source as
in the adjacent preadv-source fixture using its prepare-core.py and this
main.rt. Run check-built.sh with WORK/macos, final executable and actual
fixture core.rt. The planned active MIR callee contains exactly one preadv
and emitted 1,724 static bytes, compared with the prior three hot bodies.

## Same changing-offset 4 MiB logical pair-read workload

Same two 128-byte arrays per each of 16,384 changing-offset pairs; the
prior pair and planned pair each issue one logical preadv on every pair.
Same sampled bytes, strong Rust native pair comparator and prior Rattled
two separate reads. 25 randomized rounds after four warmups, repeated
with another seed:

| Variant | CPU ms | Wall ms | Repeat CPU ms | Repeat wall ms |
|---|---:|---:|---:|---:|
| Prior separate Rattled | 13.870 | 13.882 | 14.209 | 14.282 |
| Prior pair Rattled | 9.923 | 9.936 | 10.176 | 10.204 |
| Prevalidated Rattled pair | 8.650 | 8.682 | 8.879 | 8.896 |
| Rust native pair | 5.761 | 5.807 | 5.952 | 6.002 |

CPU saved 12.83% vs the prior pair (repeat 12.75%), cumulatively 37.64%
vs the separate Rattled reads (repeat 37.51%). All 50 paired CPU
and wall comparisons against prior Rattled pair won. The prevalidated
Rattled path still used **50.15% more CPU** than matched Rust (repeat
49.18% more), with no CPU wins. No compiler-wide or physical storage
throughput inference. Raw randomized measurements are results.json and
repeat.json. Build Rust reference from the adjacent preadv-source fixture
with rustc -O; replay compare.py with the prior signed pair, planned signed
pair, and Rust reference paths.

Integrated current source requalification at 22:32 UTC: fixture-local arithmetic proof 15/0/0 and all four named mutants rejected. Exact signed current image SHA256 `d10a8a39a59a5a0d993256d777ba7f099d8a2bd8b13193d0f55303e22793340a`, backend64/0/0 and Image9/0/0, zero stubs/skips; native current callee94 and complete boundary, checksum and cleanup checks passed. 25 rotating comparisons using current prior pair and optimized Rust: CPU prior pair10.126→planned8.877ms (−12.33%, all25 wins), prior separate13.988 (−36.54%), Rust pair5.889ms (50.74% more CPU in Rattled). Wall10.162→8.922ms; 24/25 wins against prior and 0 against matched Rust, which measured6.015ms. Raw integrated-current.json. This is cached positional IO and an explicit typed plan; no compiler-wide Rust parity or real mmap claim.
