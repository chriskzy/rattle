# Original Unicode scalar and UTF-8 byte encoder on native Apple Stage 0

Source parent 5b0f5f99a1d349f19d6411c48cc15a1cf0aed8fe. The entire original
char/ascii.rt module, and three exact char.rt source spans containing scalar
conversion (safe and unsafe), Unicode whitespace/control, UTF8 length,
encoder and last-bits helper, are assembled unchanged. The extra glue
closes the selected impl and imports the original intrinsic; a test-only
bridge calls the original private encoder. Byte offsets and hashes for
every original span and the assembled module are in source-receipts.json.
The original Drop/copy/mutable-reference contracts supply the actual
dependency closure. Unselected string/slice/panicking/radix/Unicode
case-mapping methods are not replaced by stubs.

The actual native fixture exhaustively checks every codepoint 0 through
0x110000 plus UINT32_MAX: 1,112,064 valid Unicode scalar values and 2,050
invalid inputs (every surrogate, max+1, UINT32_MAX). For each accepted
scalar, thirteen independent scalar properties are checked: acceptance,
numeric round trip, exact UTF8 length, all four encoder output bytes
including unused zeros, whitespace/control predicates and ASCII validity,
digit classification and lower/upper conversions. The independent oracle
encodes by bit shifts/masks rather than the production implementation's
arithmetic division/remainders. 14,458,882 comparisons all passed per run.

Fresh native strict Stage 0 compiled 10 MIR batches and 28 function items;
all four raw skipped/skipped.paths/stubs/uncompiled receipts zero bytes.
Backend proof admitted 64, rejected 0, holes 0; generated image proof 9/0/0.
Strict codesign and native exit 37. Signed executable SHA256:
`2a4851077752e43b46027903fe207e5f515464b495df86f56962a37a236f61ab`.
Six native invocations, median 963ms excluding first run, include subprocess
startup and oracle. Not a comparative benchmark or whole Unicode/stdlib
parity claim. No production backend edits were necessary on this branch.

Run with ANTT=/absolute/path/to/antt bash run.sh and Apple build tool
prerequisites. Stage 0 source is --unproved: backend/image proofs are
checked, not independent verification of source contracts or borrowing.
