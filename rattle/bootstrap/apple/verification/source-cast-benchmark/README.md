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

## 22 December, later pass: scalar path now proved and executable

The previously unsupported 32-bit signed/unsigned scalar casts to FP32 have
been wired through the supported MIR backend and its activation/continuation
proof. See [source smoke and recognizer](../../../../reference/stage0/tests/macos-scalar-cast/README.md).
The fresh scalar-only comparison (exact `13d7e70c0ee0a3b980f57f1e56dade50b783a0f4`)
used the same workload and 15 rotated process launches per arm. All 45 timed
runs passed the independently derived 4M-cast expected checksum. Stage 0 strict
receipt: backend 64/0/0, generated image 9/0/0, zero skipped/stub functions,
verified code signature. Four native UCVTF instructions in the scalar loop.

| Executable | Median wall ms | Range ms | Static loop instructions | Static loads/stores |
|---|---:|---:|---:|---:|
| Rattled scalar source | 108.120 | 106.925–124.100 | 916 | 461 |
| Rust -O3 scalar | 4.271 | 3.817–9.746 | 20 | 2 |
| Rust -O3 explicit NEON | 3.326 | 2.889–3.769 | 15 | 2 |

Rattled remains 25.3× slower than Rust scalar and 32.5× slower than explicit
NEON in this deliberately narrow reference-compiler workload. Its static loop
has 413 SUBs, versus 547 in the earlier packed source build. Compared to the
historical packed baseline, the scalar form has 28.8% fewer static instructions,
31.1% fewer loads/stores and a lower observed wall time (108 vs 148 ms); this is
**not a contemporaneous packed/scalar A/B speedup**. The first attempted
contemporaneous packed build was discarded when the source-identity guard
correctly detected a test file added mid-build, and the scalar was rebuilt in
fresh WORK after the tree was frozen. No gate was bypassed. Raw timing
observations: [timings-scalar-dec22.json](timings-scalar-dec22.json).

The bottleneck remains hundreds of stack-home copies and address computations,
not the one native cast itself. The native cast instruction leaf equals Rust,
while the full verified reference source compiler still needs register-resident
induction, checksum, and SIMD/scalar intermediates before parity.

### Next concrete stack-home reduction route

Inspection of the exact committed 916-instruction scalar loop found **221**
adjacent FP-relative `SUB xN,x29,#depth` + load/store instructions. Depths ranged
from 96 to 1,288; only **34** fit signed negative `LDUR/STUR` imm9 (a 3.7%
static loop instruction ceiling from that narrowly scoped fold). Most addresses
could instead fit the unsigned scaled SP-relative mode using the proved stable
`Ready` frame relation in `FrameOffsets.antt`. The safe integration points are
`bootstrap/arm64/backend/src/A64.antt:into (load w address)` for frame reads and
`Commands.antt:command_code (store/copy ...)` for frame writes. Its proof must
reuse `FrameOffsets.direct_load_runs`/`direct_store_runs` with the actual
`IsOrdered`/`HasRegisters` and rights invariants, while not selecting the stable
SP relation during temporary-stack call preparation. This is a measured
instruction-pattern opportunity, not an implemented or timed reduction.

Reproduce the static count with `otool -tvV` output from the exact scalar
binary built in the previous section (its back-edge is `0x100005450` to
`0x100004604`):

```bash
python3 frame-pairs.py scalar-disassembly.txt 0x100004604 0x100005450
```
