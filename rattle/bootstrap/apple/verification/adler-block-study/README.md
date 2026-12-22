# Proof-guided bounded Adler-32 streaming study
 
Adler state consists of sums A and B reduced modulo 65521. Applying the reduction after every byte is unnecessary within a provably bounded block. Lean establishes the exact commuting modular fold for every sequence and the recurrence upper bound when A,B start reduced and bytes are in [0,255]. For ≤5552 bytes, every intermediate fits u32; worst-case B=4,294,690,200. At 5553 bytes the worst case B=4,296,171,735 exceeds u32. The proof also proves the weighted four-byte contraction exactly equals four sequential steps, and does not restrict byte values beyond the actual unsigned byte domain. The machine code uses wrapping arithmetic; the proved bound ensures no wrapping of the checksum sums on these selected blocks.

The source-level workload is 1,421,312 generated streaming bytes, produced by the same fixed LCG and seed in all variants; generator cost is intentionally included and the code does not claim a memory-buffer or file-IO throughput result. The final Adler32 must be 0x2bc4beef. Both Rattled and Rust check the result and return exit37 (wrong exit1). The Rattled native program selects mode once via the existing Darwin loaded-input API.

Modes 0=per-byte modulo, 1=deferred modulo/256-byte block, 2=deferred/5552-byte block, 3=5552+4-way sequential unroll, 4=5552+weighted four-byte grouping. Rust 5 is a per-byte conditional-subtraction alternative. All execute the same stream count and checksum contract, with one black box on initial seed, not in the hot loop. No blanket speed gain claim. The separate scalar export path rejects this ordinary loop; the production Stage0 source path compiles it.

## Exact receipts
 
- Initial isolated verified block5552.rt signed native image SHA-256 8f75eef9354151750cd32317da26d4e8043017fae7e9f5d591a0d2d209376e7f. Cold backend64/0/0, linked image9/0/0, no skips/stubs. Checksum exit37. Eight rotated measured runs, process-launch-inclusive median 48.97ms Rattled vs 5.17ms matched Rust (-O3 native). This is **not parity**.
- Combined native image SHA-256 b3d0564cab9e23c09bd51df1bb449979754fdd6587ef644b8dc4f3202569c2aa; exact backend proof64/0/0 warm cache, fresh linked image9/0/0, no skipped/stubbed functions. All five runtime modes returned 37. All six Rust modes returned 37.
- Disassembly of the separate 5552-byte source: emitted hot-loop region 362 static instructions including 175 loads/stores and 161 SUB instructions (some branch-exclusive paths). Equivalent optimized Rust hot loop is five instructions: MADD, shifted ADD, ADD, SUBS and B.NE. Neither algebra alone nor another intrinsic can close that stack-home/address-placement gap.

The mathematical proof Adler.lean uses only Lean 4.24.0 Std tactics, no modified proof limits. Stage0 uses the existing --unproved entry because its MIR translation theorem remains incomplete; this is not a claim of a verified source frontend. The backend, resulting image and native checksum do have the existing exact checking gates.

Run on macOS ARM64 with existing Stage0 toolchain and built checker: ANTT=/path/to/antt LEAN=/path/to/lean ./run.sh. Timing logs include launch and rotating order, and should be regenerated on a quiet device rather than interpreted as pure kernel latency.

## Combined full-program comparison

After the initial high pressure subsided, lightweight Mach CPU ticks measured 35.6–46.4% idle before the first sweep and 62.3% idle after the repeat. System load averages still reflected earlier queued work. Two runs, 12 rounds each, first two discarded, every launch verifies checksum exit37. All eleven variants run in the same process-launch-inclusive measurement harness; first sweep balanced rotating order, repeat independently shuffled each round with fixed seed 20261222. No renewed compilation. Rattled executable SHA above; Rust combined executable SHA d1dcd1db54ded1abcd2233bd8672c52b195e75e86c605b73d45939c26b01f434.

| Full workload | Rattled rotated ms | Rattled shuffled ms | Rust rotated ms | Rust shuffled ms |
|---|---:|---:|---:|---:|
| Per-byte modulo |84.000|84.711|6.414|6.835|
| Modulo/256 |46.498|46.971|4.482|4.716|
| Modulo/5552 |46.112|46.754|4.375|4.581|
| Unroll4 |52.335|52.446|4.426|4.686|
| Weighted4 |59.177|59.399|4.549|4.598|
| Conditional subtraction |—|—|4.536|4.913|

The bounded block reduces Rattled elapsed time by 45.1%/44.8% (1.82x/1.81x operations/s for this workload). The 256-byte block is close. Four-way unroll and weighted grouping are negative refinements because the backend spills more intermediate state: retain their evidence, not their use as the preferred algorithm. Best Rust is the same 5552-byte block, approximately 10.54x/10.21x faster. The mathematical optimization benefits both implementations but does not close native compiler parity. The raw CSVs retain every measured observation. Rust launch overhead is not subtracted; this is end-to-end program time, not time per arithmetic operation.
