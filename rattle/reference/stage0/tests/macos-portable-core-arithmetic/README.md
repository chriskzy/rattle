# Original portable arithmetic on native Apple Stage 0

This is a bounded source-reuse experiment, not the whole production core or
an independently verified caller contract. The original signed and unsigned
unchecked integer methods (all source widths retained) are imported from production files without editing their implementations or contracts. The initial, broader candidate included signed `within` helpers, the original parent macro and a test-only bridge; that version was refused by the strict source frontend (see attempts/01-within), so the next candidate isolates the two standalone unchecked modules. The existing mini Apple core provides
`Option`, `Copy`, and `black_box`; no new intrinsic or fake
trait/target override is introduced. `prepare.py` records byte offsets and
SHA-256 for every source segment and appended glue.

The native app exercises valid unchecked add/sub/mul/neg/shl/shr, positive
and negative values, pointer-width values over 32 bits, signed arithmetic
right-shift rounding, and valid arithmetic right-shift boundaries. The failed initial candidate also attempted the signed `within` helper’s divide and saturation guards. An unsafe call
is made only under the original preconditions. This is not an exhaustive
width matrix; a successful object/image proof does not establish source
preconditions under Stage 0 `--unproved`.

Run `ANTT=/absolute/path/to/antt bash run.sh` with the native Apple bootstrap
build tooling. The runner permits no skipped or uncompiled paths, verifies
codesign and requires native exit status 37. Results are specific to the
source hash in the receipt; unselected core modules have no claim of parity.

Status (parent 1c3d9557082c1560ca62a3ce8996843a35825440): initial broader
candidate completed the 64/0/0 backend proof and named both crates; 10 MIR
batches completed, but the two fixture paths were refused (`drop is named`
in app main, `an unknown derive` in the test bridge). No executable was
published. Full strict refusal receipt is preserved. The narrower direct
arithmetic fixture is prepared; a second Apple build has not yet been run
because sustained system load is high. Do not interpret this as a successful
native core implementation.
