#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
test "$(uname -s)" = Darwin && test "$(uname -m)" = arm64
if (( BASH_VERSINFO[0] < 5 )); then
    echo "Use Bash 5 and put GNU coreutils and sed on PATH." >&2
    exit 2
fi
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
if [[ ! -x "${ANTT:-}" ]]; then echo 'Set ANTT to the built executable.' >&2; exit 2; fi
export ANTT
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/tests/src/InputArithmetic.antt"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
cp "$root/rattle/bootstrap/apple/core.rt" "$out/core.rt"
cp "$here/main.rt" "$out/main.rt"
printf 'core core.rt\napp main.rt core\n' > "$out/crates"
export WORK="$out/work" SKIPPED="$out/allow-skipped" UNCOMPILED="$out/allow-uncompiled"
touch "$SKIPPED" "$UNCOMPILED"
cd "$root/rattle"
bash reference/stage0/stage0.sh --unproved --target macos "$out/crates" "$out/inputs"
test ! -s "$WORK/macos/skipped" && test ! -s "$WORK/macos/stubs"
codesign --verify "$out/inputs"
# Do not inspect the user's environment: supply all fixture arguments/env explicitly.
status=0
/usr/bin/env -i "$out/inputs" || status=$?
test "$status" = 37 || { echo "Expected empty-env input exit 37, got $status" >&2; exit 1; }
status=0
/usr/bin/env -i RATTLED_TEST=alpha EMPTY= "$out/inputs" alpha "" "a b" || status=$?
test "$status" = 37 || { echo "Expected populated-env input exit 37, got $status" >&2; exit 1; }
grep -E 'declaration\(s\) admitted, 0 rejected, 0 with holes' "$WORK/macos/proof.log"
echo 'Verified native Mac startup argument/environment bounds: empty env, empty argument/value, spaces, exact controlled bytes, and out-of-range rejection.'
