# Original lexical-byte core source portability probe

This is a preserved strict frontend refusal, not a successful port. Source
parent: f3eff26c97452e5beb8974188f27339709359018. The source assembly
imports exact bytes of the production char/ascii.rt file from its start up
to (not including) the char-specific classes macro. The original u8
classification, case conversion, private is_within helper and complete
256-row digit-value table are retained, with original contracts. No extra
intrinsic, fake trait, altered targets or implementation approximation is
introduced. The only new core bridge invokes private digit_value.

The test fixture was intended to check sixteen byte predicates, conversions,
in-place mutations and digit lookup on all 256 byte values, plus exhaustive
case-insensitive comparison of 65,536 byte pairs, for 69,632 comparisons.
Its oracle uses explicit numeric ranges, rather than the implementation's
case bit folding or lookup table. **No native comparisons ran**.

With fresh isolated WORK, JOBS=1 and a separate cold cache directory, the
backend proof admitted 64 declarations, rejected 0, and had 0 holes. Both
crates named and nine MIR batches completed. The strict frontend refused the
two fixture paths:

* core::test_digit_value: an unknown derive
* app::check: `drop` is named

The backend could not produce the necessary MIR/layout for app::check,
so publication was refused. No skip/stub allowances were set; no native
image was published and no claim of primitive or compiler parity follows.

This is the same class of fixture failure as the earlier broader unchecked
arithmetic test. The mini Apple core has Copy but no Drop language trait.
Production library/core/src/ops.rt supplies the real Drop trait and
drop_for_copy/drop_for_mut language implementations; the latter models
borrow closure and is not safely replaced with an empty/drop-no-op stub.
This is a concrete dependency-closure lead, not an established causal fix.
The exact source-level refusal is preserved so a future targeted production
Drop dependency experiment can discriminate it.

Run with ANTT=/absolute/path/to/antt bash run.sh, standard native Apple
bootstrap tools, and fresh WORK. The test retains empty strict allowlists.
