# FP16 matrix probe on Apple M4 Max

Upstream Rattle's [MIR float formats](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/compiler/mir/src/ty.rt#L56-L75)
are binary32/binary64. The experimental Apple Stage 0
[scalar ABI](../../../../README.md#c-and-swift) accepts integers and
booleans, not FP16, float or vector exports. Existing Linux packed
f32/f64 arithmetic is not an FP16 matrix backend. Do not infer lack of
FP16 silicon support from the compiler gap.

Native C proof-of-concept: FP16 inputs, FP32 accumulation and output,
no packing overhead or memory allocation in the timed region. Two loop
structures (one output row or four sharing the right-hand loads) crossed
with two inner loops (widen to FP32 then FMA or use FP16 multiply-long
accumulating in FP32). Clang binaries emit FMLAL/FMLAL2. M4 Max medians
in microseconds, twelve rotations per shape using preloaded arrays:

| M×K×N | Single-row: widen | Single-row: FP16 | Four-row: widen | Four-row: FP16 |
|---|---:|---:|---:|---:|
| 1×256×128 | 3.218 | 2.955 | 3.217 | 2.955 |
| 16×256×128 | 51.455 | 47.245 | 17.176 | 16.982 |
| 128×256×128 | 411.022 | 377.957 | 137.391 | 135.913 |

The roughly 3× win on the multi-row shapes is primarily data reuse:
when both paths share the same tile, the FP16 instruction adds only
about 1% on these shapes. On the single-row shape (no row reuse), native
FP16 is about 8% lower elapsed against the widening path. No comparison
to MLX, Accelerate or GPU libraries, and no whole-model claim.

The scalar oracle and all four C candidates kept the same accumulation
order. Checks covered 1,778,112 finite bit comparisons (including
odd columns, partial tiles and zero inner dimensions), and 7,056
exceptional comparisons (sign/bit match except NaN class only; no
NaN payload or exception-flag contract). This is not a proof of Rattle
code generation, or a claim that arbitrary FP16 matrix products preserve
FP32 input precision.

Rerun on Apple Silicon with the relevant instruction support:

```sh
xcrun clang -O3 -mcpu=apple-m4 -ffp-contract=off -Wall -Wextra -Werror mat.c -o mat
./mat
otool -tvV mat | grep -i fmlal
```

Suggested compiler sequence: specify binary16 conversion and its
rounding/special-value behavior; verify one FP16×FP16→FP32 vector
multiply-accumulate and bounded loads; then test a tiled kernel and
compare against existing platform libraries. Keep it opt-in until
instruction, accuracy and workload measurements agree.
