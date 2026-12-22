#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
# Requires Bash 5, GNU sed/coreutils, Apple native tools, and pre-built ANTT.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)/rattle
: "${ANTT:?Set ANTT to absolute path of the built checker}"
out=$(mktemp -d)
echo "Receipt directory: $out"
python3 "$here/prepare.py" --rattle-root "$root" --out "$out"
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
echo "Strict empty skip/stub receipts, signed binary exited $rc"
shasum -a 256 "$out/program"
