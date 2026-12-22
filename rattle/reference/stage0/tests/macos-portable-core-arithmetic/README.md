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

Status (parent 1c3d9557082c1560ca62a3ce8996843a35825440):
* Broader candidate: backend proof 64/0/0, 10 MIR batches, strict refusal of
  the test fixture (see attempts/01-within). No publication.
* Narrower candidate, first run: backend 64/0/0 and image 9/0/0; 7 MIR
  batches and zero skip/stub paths, but a source receipt was copied into the
  hashed reference subtree before publication. The fingerprint gate correctly
  rejected publication (attempts/02-fingerprint). No bypass was attempted.
* Narrower candidate, fresh immutable input run: compiler exited 0; all four
  raw skip/stub receipts empty; backend proof 64 admitted, 0 rejected, 0 holes;
  image proof 9 admitted, 0 rejected, 0 holes. The signed native executable
  passed strict codesign and returned 37. 7 MIR batches and 13 emitted original
  arithmetic functions (callee name/ID receipt). SHA-256 of published binary:
  `9c155347e122bb7524d04ecc267643d35835e6acf7bde506f6cccb0b496819a0`.

No production compiler or library source changes were needed for this subset.
The production functions retain their original contracts; Stage 0 is not
a caller-side proof of those contracts. 128-bit and other widths are present
as source, but only u32, usize and i32 actually called in this fixture.

### Previously refused original signed helper closure: accepted

After the absent-Drop sentinel correction, the unchanged broader candidate
from `attempts/01-within` compiled at `d3594c48b116cfb16acf5b59839f81ecb038f0d5`.
It selects the original signed `within` module and its parent macro as well as
the integer-limit prefix and unchecked arithmetic modules. The earlier
`an unknown derive` and `drop is named` refusals are gone. The original
source checks exercise safe/unsafe divisor detection, the two saturation
ends, unchecked arithmetic and pointer-width values. No source contract
or skip allowance was changed. Strict signed executable returned 37, all
four skip/stub receipts empty, 11 MIR batches, backend 64/0/0 (validated
unchanged signed cache); native executable SHA256
`b15a0a719f8f1ad4e7ae040a562c40ad716eb494fda17bd1d498c8ca3dc335bd`.

To repeat the exact original candidate, with Bash 5 and Apple build tools,
from the Rattle directory:

```sh
d=$(mktemp -d)
python3 reference/stage0/tests/macos-portable-core-arithmetic/attempts/01-within/prepare.py --rattle-root . --out "$d"
WORK="$d/work" JOBS=1 JOB_MEMORY=3 SKIPPED="$d/skipped.allow" UNCOMPILED="$d/uncompiled.allow" \
  bash reference/stage0/stage0.sh --unproved --target macos "$d/crates" "$d/program"
for f in skipped skipped.paths stubs uncompiled; do test -f "$d/work/macos/$f" && test ! -s "$d/work/macos/$f" || exit 1; done
codesign --verify --strict "$d/program"
rc=0; "$d/program" || rc=$?; test "$rc" = 37
```

This is native Stage 0 source compatibility and compiled-code verification,
not a proof of every original source contract or complete core support.
