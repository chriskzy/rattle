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
# Independently check the current Apple SDK's scalar fcntl ABI before executing source.
xcrun clang -Wall -Wextra -Werror "$here/layout.c" -o "$out/layout"
"$ANTT" check --no-cache "$root/rattle/logic/darwin/calls/tests/src/Lib.antt"
"$ANTT" check --no-cache "$root/rattle/logic/darwin/calls/src/Proofs.antt"
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/tests/src/Lib.antt"
"$out/layout"
cp "$root/rattle/bootstrap/apple/core.rt" "$out/core.rt"
cp "$here/main.rt" "$out/main.rt"
printf 'core core.rt\napp main.rt core\n' > "$out/crates"
export WORK="$out/work" SKIPPED="$out/allow-skipped" UNCOMPILED="$out/allow-uncompiled"
touch "$SKIPPED" "$UNCOMPILED"
cd "$root/rattle"
bash reference/stage0/stage0.sh --unproved --target macos "$out/crates" "$out/fcntl"
test ! -s "$WORK/macos/skipped" && test ! -s "$WORK/macos/stubs"
codesign --verify "$out/fcntl"
mkdir "$out/native"
status=0
(cd "$out/native" && umask 0 && "$out/fcntl") || status=$?
test "$status" = 37 || { echo "Expected fcntl exit 37, got $status" >&2; exit 1; }
grep -E 'declaration\(s\) admitted, 0 rejected, 0 with holes' "$WORK/macos/proof.log"
echo 'Verified Darwin descriptor source: scalar variadic ABI, CLOEXEC flag independence, shared NONBLOCK status, duplicate ownership, EOF and errno; exit 37.'
