# Periodic logical masks and leaf shift fusion (opt-in)
 
The Apple ARM64 backend can now encode nonzero, non-all-ones, unrotated repeated single-one-run masks directly as AND/OR/XOR logical immediates. The exact decoder models actual full-width machine semantics. The leaf peephole combines an immediate shift and following OR only when all decoded instruction shapes and widths match and the temporary is dead after the replacement or overwritten by the OR. It also deletes an unused MOVZ, and fuses the exact terminal low/high-half packing sequence. Unknown instructions block liveness analysis. A compiler image still passes the ordinary exact source/MIR/machine checker before emission; no proof budgets or trust gates changed.

This remains behind `--prefer-latency`. Default output for the matched Morton and logical controls is identical to the parent. Scope: unsigned 32/64-bit scalar leaf objects, not SIMD, arbitrary ROR mask encodings, or stack/control-flow workloads.

## Measurements (M4 Max, Rust 1.91.1 -O3 native)

Both Morton implementations accept arbitrary u32 arguments and interleave their low 16 bits. All variants receive the same data and independently checked outputs. 40 rotated rounds, first 10 discarded, 1M calls per variant per round; same process, matched native dylibs, median ns/call (including harness and call overhead). In concurrent system load this is scoped evidence, not an isolated CPU cycle count.

| Variant | ARM instructions incl. return | Dependent ns | Independent ns |
|---|---:|---:|---:|
| Parent, packed scalar |43|6.9695|1.7742|
| Pass 1: periodic immediates |26|6.7311|1.6293|
| Pass 2: adjacent shift-OR |21|6.7911|1.5213|
| Final: dead constants and terminal pack |16|6.5939|1.3870|
| Rust separate planes |24 (vectorized)|14.3664|1.3738|
| Rust packed scalar |14|6.0022|1.2920|
| Rust explicit PMULL |9|6.0609|1.1150|

Final: 5.4% less dependent latency and 21.8% less independent time against Rattled parent; no superiority against the best matched Rust alternative. 3,211,264 exact oracle comparisons per timing mode. The plain source counterpart is Rust packed; separate planes and explicit carryless multiplication are fair alternative algorithms, not omitted controls.

First run independently measured a 14-instruction candidate with additional W-copy/low-extract fusion (parent 6.3510/1.7694ns, candidate 5.6165/1.3111ns). It was **rejected**, despite successful Morton and logic checks, when universal modular normalization facts changed the proof state for a genuine u64 low mask and the existing low-mask regression failed. The final backend has **no** such rewrites. The rejected candidate's timing vectors and disassembly are retained for audit only, not a promoted result. `safe-dependent.csv` and `safe-throughput.csv` are final; in each CSV ID 0–6 maps to the seven table rows. The earlier `dependent.csv` / `throughput.csv` instead use rejected 14-instruction candidate at ID3.

## Verification

- 2,157 exact encoder-vs-Apple assembler instructions; 531 generated concrete decoder equations, 14 guard declarations.
- Cold backend Arm64 144/0/0, Bitwise 12/0/0, Scalar 149/0/0. Exact output checks Morton, logical controls, old low-mask and old rotation each 3 admitted/0 rejected/0 holes.
- Additional 1,441,792 logic/fusion oracle comparisons (AND, OR, XOR, sparse mask fallback, conversion/rem, both shift operands used). Previous rotation policy object byte-identical to its measured hash.
- Exact final object SHA-256: Morton `be5e980b17cb78da59590ae7a2c256ad519ea376d6f0f3ade2cf9671221de059`. Logic `f535475e00ab707bf2246e2e62f3e0268a796d3eac69f5c4dc5ed58823d5c488`. Low-mask policy `c39dfe4f70fc2d9f6bc5941acb2970cfa2cf34cfb38eb756f8b1e97d2b8c9572`. Rotation `2b7e595d8d0d014793e8495497b920e00d68df3be176ec76f73274fcde73dbea`.

The independent Lean 4.24.0 theorem `PMULL.lean` proves the GF(2) identity for all 2^32 input pairs: the low/high halves of the carryless square of packed 16-bit values interleave exactly. This is a mathematical result only; the backend does not model PMULL yet. No claim of verified Rattled PMULL code generation follows. The Rust explicit PMULL control is independently native-tested and gives a credible next target.

Run `ANTT=/path/to/antt LEAN=/optional/path/to/lean ./run.sh /path/to/clean-parent-worktree` on Apple Silicon. The parent is exact commit 30274ed4d7e03e6d7ef7146bbce09fcafb59b153. Fresh comparison reruns parent/final with three Rust controls and all logic checks; use the raw CSVs for earlier tuning stages.
