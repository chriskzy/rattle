# Remove redundant Apple shift-count copies

For a strict unsigned 64-bit shift, a known nonnegative i32 count is already
zero-extended in its live ARM64 register. The compiler can reuse the register
for the instruction instead of widening into a scratch register. It restores the
original facts about the count afterward. Unknown counts, negative counts,
wrapping shifts, rotates, and other operand types keep their prior lowering.

The verified object for the fixed [pixel kernel](../kernel-study/compaction.rt)
drops from 42 to 37 instructions. On an M4 Max, five independent runs of 24
rotating in-process batches had medians of 1.4521 ns before and 1.3154 ns after
per call (9.4% lower); the Rust control was 1.0367 ns. All 131,074 inputs were
checked against a scalar oracle for all three binaries. The timing includes
the identical indirect ABI call and surrounding loop on both sides.
These are results for one tiny kernel, not an FFmpeg or matrix speedup.
The numerical rows are in [m4-max.csv](m4-max.csv).

Set ANTT to the built checker and run:

```sh
bash check.sh
```

For a two-object timing rerun, build the same kernel before and after with
`bootstrap/apple/build.sh --object macos SOURCE OUTPUT`. In a temporary
working directory link both objects using `xcrun clang -dynamiclib`, naming
the outputs `shift-before.dylib` and `shift-after.dylib`. Then compile
`timing.rs` using `rustc --edition=2021 -O -C target-cpu=native` and run it
from that directory. Each invocation writes one CSV data row.
