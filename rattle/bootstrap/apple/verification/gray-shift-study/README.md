# Exact Gray-code inverse and shifted EOR (opt-in)
 
A serial 32-bit Gray decoding scan XORs up to 32 shifted inputs. Its inverse is a product of five GF(2) transformations, each doubling the covered prefix: XOR with logical right shifts 1, 2, 4, 8 and 16. This is a useful bounded whole-workload specialization for digital encoders and Gray-index conversion, not an artificial single arithmetic instruction. The Lean 4.24.0 proofs show the formula equals the full scan and is both the left and right inverse of encoding for **every u32**. Shift-XOR distribution and associative/commutative normalization prove the first equality; naive SAT timed out, but the exact algebraic proof is immediate. No input-domain restriction or unchecked assumptions.

The Apple backend now recognizes exact EOR shifted register operands in the existing opt-in straight-leaf peephole, with the real ARM bitwise machine decoder. It additionally retargets an exact terminal shifted OR/EOR followed by a same-width ABI-result move, while rejecting SP, noncaller-saved registers, invalid shift counts, mixed-width return moves and live intermediate outputs. Every emitted image still requires exact source/MIR/machine verification. No default optimizer policy, proof budget or trust change.

## Three refinements

1. Prove the bounded five-stage inverse rather than reconstructing the result through a serial scan. Parent Rattled compiles the exact formula to 12 instructions.
2. Fuse the five shift-XOR pairs, reducing to 7 instructions.
3. Safely retarget the final shifted EOR to the return register, reaching 6 instructions including RET.

The closed-form algorithm is explicit source, not automatic compiler rewriting of any unrelated loop.

## Native result, Mac M4 Max, Rust native -O3

Median ns/call (1M calls/variant/round, 36 rotated rounds, first 6 discarded), includes matched native dylib and measurement overhead.

| Variant, CSV ID | Dependent ns | Independent ns |
|---|---:|---:|
| 0 Rattled parent, same formula |4.1229|1.1287|
| 1 Fused shifts |4.1245|1.1314|
| 2 Final, no extra move |3.8685|1.1276|
| 3 Rust loop until zero |11.4679|11.3889|
| 4 Rust 32-step fixed scan |8.4671|1.2862|
| 5 Rust same optimized formula |3.8688|1.1275|
| 6 Rust explicit PMULL |5.0468|1.0682|

Final is 6.17% lower latency than identical parent source (6.58% more dependent operations/s) with essentially neutral independent throughput. It matches the best dependent-latency Rust control and does not beat Rust PMULL throughput (~5.6% higher ns/call). A naive Rust scan loses heavily, but it is not a credible optimized comparison; both alternative optimized Rust implementations are included. Native equivalent results match the proof for all tested inputs. The same data, loop, ABI and benchmark harness for all variants. CPU/system load concurrent; timings not a processor-wide claim.

3,670,688 independent native oracle comparisons per timing mode across seven native variants, including every single-bit input, complement, and predecessor. 564 exact shifted EOR encodings independently compared with Apple assembler. Seven additional structural guard declarations (including live source, mixed width, and reserved encoding controls). Cold Arm64 146/0/0, Bitwise 13/0/0. Final object 3 admitted, 0 rejected, 0 with holes; SHA-256 `7848f27bc148cc5c99185c87331e9b2595a0c85401cb5b4372979d0fde3b1284`. Additional 2,621,440 native shifted XOR/liveness oracle comparisons (u32/u64 left and right; a live shift temporary); exact source controls check 3/0/0. Earlier Morton, logical, low-mask, and rotation policy objects remain byte-identical, and compaction passes its machine proof. Gray default parent/final objects are byte-identical.

Run `ANTT=/path/to/antt LEAN=/optional/path/to/lean ./run.sh /path/to/exact-parent` on Apple Silicon; exact parent b1cb1d1f44eee1e33aed16d560c263a0bc5402c4. Fresh runner repeats parent/final plus all four Rust controls. Historical pass1 measurement remains in raw CSV; unless PASS1_DYLIB is supplied, fresh runner duplicates final in ID1.
