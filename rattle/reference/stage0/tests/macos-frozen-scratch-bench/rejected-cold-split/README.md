# Rejected cold-continuation split

Diagnostic only; `core.patch` is not applied. It moved the tile's cold
short/error loop into a separate private function and used a direct
array-pointer-to-byte-pointer cast rather than an indexed zero. The actual
native build had no skipped/stub functions, backend64/0/0 and image9/0/0;
signed executable exited37 after the same exact 16,384 × 256-byte preads and
checksum 2,088,960. Candidate SHA256
`ad9c5fcb8623f7f02779da5910263dd386f804a6d513299408643727dd122afd`.

The hot pread tile function's static body shrank from 3340 bytes to 1132
(66.1% smaller); the new cold function is 2716 bytes. The generated hot MIR
has the direct pread only, neither pointer exposure nor a map effect. The
cold function has the separate retry pread and original-provenance
`with_addr`. No source borrow verification claim.

Fresh matched randomized 25-round CPU median tile 6.092 ms versus split
6.003 ms (1.46% less; 14/25 paired wins), Rust 4.976 ms. Wall 6.153→6.042 ms
(13/25 wins). An independent 40-round repeat had tile 5.8575 ms versus split
5.8865 ms (0.50% **more** CPU; 21/40 wins with one tie), Rust 4.8555 ms.
Wall 5.887→5.907 ms. These medians and weak paired win rates do not support
promoting a speed improvement. Existing tile remains the selected code;
no production API or unsupported claim changed. The extra simulated cold
continuation fixture was not needed or run for the rejected candidate.

`measurements.json` and `repeat.json` retain exact paired rows. Apply the
patch only in an isolated candidate tree using the same tile fixture and
build gates; do not apply it in the current selected implementation. The
comparison included original snapshot, reusable scratch, direct first read,
prevalidated tile, split candidate and optimized Rust for each round.
