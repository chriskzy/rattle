# Original lexical-byte core source portability probe

The original byte classifiers, case conversion, private is_within helper and
complete 256-row digit-value table are imported (exact bytes, original
contracts) from the production char/ascii.rt prefix. No approximation or target
override is used. The subsequent char-specific methods require the full scalar
conversion closure and remain deliberately unselected. The only new bridge
calls the private digit lookup without changing its original visibility.

The first source attempt on f3eff26c97452e5beb8974188f27339709359018 refused
the normal root function core::test_digit_value ("an unknown derive") and
app::check ("`drop` is named"). See attempts/01-missing-drop. Missing Drop
lang lookup yields sentinel ID 0, the same ID as the core root. Reference
Elaboration/Bodies and Checks/Operands compared the returned ID as if it were
a real Drop trait, misclassifying calls to ordinary core-root functions.
That explains the specific fixture errors; another dedicated frontend
regression probe should test the absence case without loosening real drops.

The successful source closure on 6f32c1924ca9270eec804e5829066e5008d29289
adds exact original bytes from production library/core/src/ops.rt: the Drop
trait, drops_something, and language-provided Copy and mutable-reference
implementations. The latter's borrow old/new equality contract and original
logical effects remain intact. We do not create a fake drop no-op, add
invented impls, or include unsupported pinned/tuple/generic Drop families.
This is an overlay to demonstrate source reuse, not full mini-core promotion.

The native fixture checked sixteen byte properties for 256 inputs and
65,536 case-insensitive byte-pair comparisons, **69,632** total. Expected
answers use independent numeric ranges rather than the production bit fold
or digit table. All native checks returned success (37). Includes all 256
digit table entries and mutable reference case conversion. Backend proof
64 admitted, 0 rejected, 0 holes; image proof 9 admitted, 0 rejected, 0
holes; 9 MIR batches, all four raw skip/stub files empty. Strict codesign
verified. Signed binary SHA-256:
`87313dbf29a35cb8b8ff3d0906cbdf353e65e265d3da6f468360e464ed4361e9`.

Run with ANTT=/absolute/path/to/antt bash run.sh, standard Apple tools,
and fresh cache/WORK if desired. This Stage 0 run is deliberately --unproved
(source-level contracts not independently proved), with proof of backend and
generated image. Do not claim full production core portability from it.
