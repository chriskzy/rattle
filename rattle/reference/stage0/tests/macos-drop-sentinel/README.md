# Missing Drop language-item ID is not the core root's trait ID

Reference lookup `lang items "drop"` returns zero for absence. Core's root
ID is also zero. Before this fix, the reference frontend compared the
returned ID directly in body elaboration and call checking. A normal
core-root function was mistaken for a Drop method and sent to derived-body
dispatch; its caller was falsely treated as an explicit drop invocation.

The fix adds a nonzero guard only at those two special cases. It does not
add Drop, grant any Drop trait bound, change the production Drop spec, or
allow explicitly naming a real destructor. The existing real Drop
sentinel-independent comparisons still hold with a nonzero ID. Other
language-item handling and trait satisfaction are unchanged.

Minimal actual two-crate frontend control (core absent Drop, regular
`twice` root/wrapper): before, `an unknown derive` in core::twice and
``drop` is named` in app::main; after, zero skipped/failed from the same
`add_crate macos` and `translate_batch`.

Real Drop control imports the exact production Drop trait, copy and mutable
reference implementations; a normal Guard destructor plus its caller
translates, while app::explicit's direct Drop::drop is refused both before
and after. The after controls were rerun with --no-cache and matched exactly.
These tests exercise the actual reference elaborator, not a synthetic
reimplementation. The control destructor was translated, not separately
executed natively.

The strict fresh Stage 0 minimal no-Drop app was signed, verified and
executed natively (exit 37). Backend proof 64/0/0, image proof 9/0/0, all
four raw skip/stub receipts were zero bytes. Signed SHA-256:
`d493f1e529f974fb5633e607b5b224dad55ac2860afb333ea7176e70095082ac`.

Run with ANTT=/absolute/path/to/antt bash run.sh under the same Apple
Stage 0 tool prerequisites. This remains --unproved source; backend and
generated image proofs are checked, not full source contracts.
