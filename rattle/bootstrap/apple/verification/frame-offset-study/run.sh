#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
# Experimental binary copies only, never overwrite input or promote to release.
test "$(uname -s)" = Darwin && test "$(uname -m)" = arm64
if (( BASH_VERSINFO[0] < 5 )); then echo 'Use Bash 5 with GNU tools on PATH.' >&2; exit 2; fi
: "${ANTT:?Set ANTT to built checker}"
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
out=$(mktemp -d)
echo "Receipts: $out"
export ANTT
cd "$root/rattle"
for mode in raw identity cast; do
  build="$out/$mode-build"; mkdir "$build"
  cat bootstrap/apple/core.rt reference/stage0/tests/macos-packed-source/extra-core.rt > "$build/core.rt"
  if [[ $mode == cast ]]; then cp "$here/../source-cast-benchmark/packed.rt" "$build/main.rt"; else cp "$here/$mode.rt" "$build/main.rt"; fi
  printf 'core core.rt\napp main.rt core\n' > "$build/crates"
  export WORK="$build/work" SKIPPED="$build/allow-skips" UNCOMPILED="$build/allow-stubs"
  touch "$SKIPPED" "$UNCOMPILED"
  bash reference/stage0/stage0.sh --unproved --target macos "$build/crates" "$out/$mode-original" > "$build/build.log" 2>&1
  test ! -s "$WORK/macos/skipped" && test ! -s "$WORK/macos/stubs"
  codesign --verify "$out/$mode-original"
  python3 "$here/probe.py" "$out/$mode-original" "$out/$mode-patched" > "$out/$mode.json"
  codesign --force --sign - "$out/$mode-patched"; codesign --verify "$out/$mode-patched"
  python3 "$here/compact.py" "$out/$mode-patched" "$out/$mode-compact" "$out/$mode.json" > "$out/$mode-compact.json"
  codesign --force --sign - "$out/$mode-compact"; codesign --verify "$out/$mode-compact"
done
python3 "$here/measure.py" "$out"
