# Exact integer MLA and USRA 4S

The ARM64 instruction model now recognizes only the exact 128-bit four-u32 vector MLA and unsigned shift-right-accumulate encodings (amount 1–32). Neither FP status nor saturation semantics is involved. Integer multiplication and addition wrap independently per lane. Existing unsupported element widths and neighboring instruction classes remain unchanged. Existing packed lane semantics are reused.

Cold AnTT IntegerAccumulate: 25 admitted, 0 rejected, 0 holes, including all-u32 inputs for symbolic packed MLA and USRA #24. Full existing ARM model test suite: 174 admitted, 0 rejected, 0 holes for this isolated parent. Native Apple Silicon clang inline-assembly test passed 6,291,456 lane comparisons (including wrapping and destination/source aliasing) and 1,572,864 FPSR preservation comparisons. Restores original FPSR. No source compiler emission or throughput claim.

Reproduce: `xcrun clang -O3 native.c -o /tmp/integer-accumulate-native && /tmp/integer-accumulate-native`.
