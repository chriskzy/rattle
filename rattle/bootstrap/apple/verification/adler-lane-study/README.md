# Delayed-lane checksum exploration

This separates independent affine LCG streams from reconstructing the order-dependent checksum. For width W and g complete groups, let S_i=sum of the bytes seen at lane i, T_i=sum of its earlier cumulative S_i before each group. Then final A=a+sum(S_i), B=b+W*g*a+W*sum(T_i)+sum((W-i)*S_i), with every arithmetic operation valid modulo 2^32. The index i is zero-based. The next scalar tail starts at the last lane's final state. A reverse-affine initial vector yields stream i after its first W-step jump; inverse/forward composition is proved.

Lean 4.24.0 Lanes.lean proves arbitrary widths, counts and byte values, unrestricted u32 wrapping sums, arbitrary row lists, the affine inverse and forward iterate identities, and exact lane positions. No sorry or extra axioms. The native prototypes are Rust controls, not emitted Rattled code. The stronger aggregate design sums earlier S across vector groups into one vector accumulator, reducing live vector registers and allowing width40/48.

Matched M4 Max signed native dylibs, rotating 12 measured rounds following four warmup; every round checksum checked. First sweep 815,000 native oracle comparisons, second 916,875. At 5552 count, medians ns/call:

|Variant|Elapsed|
|---|---:|
|Verified Rattled scalar four-step grouped (earlier exact object)|1846.75|
|Strong Rust four-step grouped|1827.52|
|Rust delayed width4|1289.01|
|Rust delayed width8|651.07|
|Rust delayed width12|410.70|
|Rust delayed width16|351.12|
|Rust delayed width24|318.07|
|Rust delayed width32|318.58|
|Rust aggregate width40 (second sweep)|297.45|
|Rust aggregate width48 (second sweep)|297.99|

Second sweep width24 and width32 controls 317.56 and 316.24 respectively. Strongest current control is width40, ~6.14x prior Rust grouped; cannot claim it as Rattled throughput. Small counts remain scalar fallback and large widths have setup cost. Width56 and64 slower, likely spill/register pressure, observed not asserted.

Reproduce from this directory: rustc --edition 2024 --crate-type cdylib -O -C target-cpu=native lanes.rs -o lanes.dylib and similarly lane-alt.rs. Compile bench-lanes.c using clang -O3. Supply each executable dylib and function (e.g. ./bench-lanes ./lanes.dylib:adler_group ./lanes.dylib:lanes24 ./lane-alt.dylib:aggregate40). The scripts lane-gen.py and alt-gen.py generate the checked-in Rust source from the original control. Verified Rattled object can be linked as a dylib separately; do not compare with another ABI. Median is ns per call, not ns per byte.

Handwritten native prototypes (not yet end-to-end verified source emission) compared full rotating matched controls. Direct MUL+ADD width24/32/40 all slower than Rust40 (best 396ns vs298ns at5552). Pair-unrolled rotating destination registers avoids an extra state copy for MLA and enables narrower volatile-only register allocations. Pair width36 with 3 separate prior accumulators: 298.031ns vs Rust40 297.261 at5552, 3289.785 vs Rust40 3402.705 at65535. Pair width24 with 6 prior vectors: 304.396ns at5552. 713,125 native oracle checks for the paired sweep. Width40 single prior chain very slow, rejected; prior accumulation is a genuine scheduling constraint. These are separate assembly candidates, not a Rattled-vs-Rust win.
