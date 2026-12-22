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
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
cp "$root/rattle/bootstrap/apple/core.rt" "$out/core.rt"
cp "$here/main.rt" "$out/main.rt"
printf 'core core.rt\napp main.rt core\n' > "$out/crates"
export WORK="$out/work" SKIPPED="$out/allow-skipped" UNCOMPILED="$out/allow-uncompiled"
touch "$SKIPPED" "$UNCOMPILED"
cd "$root/rattle"
bash reference/stage0/stage0.sh --unproved --target macos "$out/crates" "$out/io"
test ! -s "$WORK/macos/skipped" && test ! -s "$WORK/macos/stubs"
codesign --verify "$out/io"
mkdir "$out/native"
status=0
(cd "$out/native" && umask 0 && "$out/io") || status=$?
test "$status" = 37 || { echo "Expected I/O exit 37, got $status" >&2; exit 1; }
printf 'ABxDE' > "$out/expected"
cmp "$out/native/stage0-data.bin" "$out/expected"
test "$(/usr/bin/stat -f %Lp "$out/native/stage0-data.bin")" = 600
grep -E 'declaration\(s\) admitted, 0 rejected, 0 with holes' "$WORK/macos/proof.log"
echo 'Verified source-generated Mach-O: positional and sequential I/O, offsets, sync, truncate, create mode, pipe, dup and errno; exit 37.'
