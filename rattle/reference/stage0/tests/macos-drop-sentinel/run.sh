#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)/rattle
: "${ANTT:?Set ANTT to absolute path of the built checker}"
out=$(mktemp -d)
echo "Receipt directory: $out"
mkdir -p "$out/core" "$out/app" "$out/probe"
cp "$here/core.rt" "$out/core/lib.rt"
cp "$here/main.rt" "$out/app/main.rt"
printf 'core core/lib.rt\napp app/main.rt core\n' > "$out/crates"
touch "$out/skipped.allow" "$out/uncompiled.allow"
export WORK="$out/work" JOBS=1 JOB_MEMORY=3
export SKIPPED="$out/skipped.allow" UNCOMPILED="$out/uncompiled.allow"
(cd "$root"; bash reference/stage0/stage0.sh --unproved --target macos "$out/crates" "$out/program" > "$out/stage0.log" 2>&1)
for f in skipped skipped.paths stubs uncompiled; do
  test -f "$out/work/macos/$f"
  test ! -s "$out/work/macos/$f"
done
codesign --verify --strict "$out/program"
rc=0
"$out/program" || rc=$?
test "$rc" -eq 37
echo "Strict empty skip/stub receipts; signed binary exited $rc"
shasum -a 256 "$out/program"
# Actual reference frontend control with the production Drop trait.
cp "$out/work/macos/antt-project.json" "$out/probe/"
python3 "$here/probe.py" "$root" "$out/probe"
"$ANTT" nf --no-cache --step-limit 10000000000 "$out/probe/src/Absent.antt" value > "$out/absent.log" 2>&1
"$ANTT" nf --no-cache --step-limit 10000000000 "$out/probe/src/Actual.antt" value > "$out/actual.log" 2>&1
test "$(tail -1 "$out/absent.log")" = 'translated [] []'
# The only refused item is explicit direct Drop::drop, not Guard's destructor/main.
test "$(tail -1 "$out/actual.log")" = 'translated [] ((18, 97 ∷ 112 ∷ 112 ∷ 58 ∷ 58 ∷ 101 ∷ 120 ∷ 112 ∷ 108 ∷ 105 ∷ 99 ∷ 105 ∷ 116 ∷ [], RattleReference.Prelude.Failures.invalid "`drop` is named") ∷ [])'
echo 'Real Drop destructor translated; explicit Drop::drop refused'
