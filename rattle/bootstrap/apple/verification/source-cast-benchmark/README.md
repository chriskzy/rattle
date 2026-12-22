<!-- SPDX-License-Identifier: LicenseRef-MITNC-1.0 -->

# Source-generated ARM64 conversion loop versus Rust

M4 Max, macOS 27.2.1, 22 December 2026. Rust 1.91.1 with opt-level=3 and target-cpu=native. One million groups of four pseudorandom
unsigned 32-bit integers, converted to binary32 with nearest-even
rounding, then summed as raw 32-bit words with wrapping addition.
An independent Python IEEE encoding oracle computed checksum
`0xb95b154f`; every valid executable checks this checksum and exits 37.
The checksum is not a per-lane equality proof; the earlier packed-cast
oracle and backend proof separately cover the conversion.

| Executable | Median wall ms | Range ms | Static loop-region instructions | Load/store instructions |
|---|---:|---:|---:|---:|
| Rattled ARM64 reference packed | 147.819 | 146.894–165.364 | 1,286 | 669 |
| Rust -O3, scalar | 3.476 | 3.094–4.647 | 20 | 2 |
| Rust -O3, explicit NEON | 2.692 | 2.367–3.440 | 15 | 2 |

15 rotated process launches per variant after warmup; timings include
process startup and checksum, not just cast instructions. All 45 measured
runs checked the expected checksum. Raw observations are in
[timings.json](timings.json). Rattled is **42.5× slower** than optimized
scalar Rust and **54.9× slower** than explicit NEON in this narrow test.
Its actual conversion is now packed; the emitted loop region still
contains 547 static SUBs (mostly stack-home address calculation) and
669 static load/store instructions rather than 2. Static disassembly
counts include branch alternatives, not dynamic performance counters.

The exact checked-in runner repeated the result: 153.118 ms Rattled,
3.789 ms Rust scalar, 2.818 ms Rust NEON (40.4×/54.3× gap). All 45
additional timed checks passed; [second raw run](timings-rerun.json).

The packed source build took 67 seconds including compiler and generated
image checking (concurrent scalar build; do not use as a compiler-speed
benchmark). Generated image: 9 declarations admitted, no rejections or
holes; empty skip/stub lists, ad-hoc signature valid, native execution
returned 37. Stage0 retains its existing unproved source-to-MIR boundary.

The scalar source variant was also attempted, but was **not timed**. Its
single function became a stub and the generated image proof failed.
The ARM64 scalar `float_code` only accepts float formats on both sides
of `rounding_cast`; no scalar int-to-float selection exists. No baseline
speed is assigned to unsupported code.

## Reproduce

From the repo root with native Apple tools, Bash 5, GNU tools on PATH,
Rust and Python installed, and built AnTT:

```sh
export ANTT="$PWD/antt/target/release/antt"
bash rattle/bootstrap/apple/verification/source-cast-benchmark/run.sh
# Optional: attempt the currently unsupported Rattle scalar variant:
bash rattle/bootstrap/apple/verification/source-cast-benchmark/run.sh --try-scalar
```

## Next engineering target

Do not optimise this one UCVTF instruction. The shared backend allocates
a stack home for each local in [homes_from and plan_for](../../../backend/src/Control.antt);
[Operands.write](../../../backend/src/Operands.antt) routes copies through
[Objects.move](../../../backend/src/Objects.antt). Reuse proven target-independent
[MIR promotions and copy elimination](../../../../compiler/backend/passes/optimize/README.md), then use register-resident scalar
induction/checksum and SIMD temporary homes to eliminate the redundant
loads, stores and address computation. Validate frame/lifetime aliasing,
control edges, default FPCR and exact output on fresh data before enabling
each optimisation. The scalar conversion unsupported gap is separate.
This is one compute-heavy reference-compiler experiment, not a general
comparison to the full, optimizing production compiler.
