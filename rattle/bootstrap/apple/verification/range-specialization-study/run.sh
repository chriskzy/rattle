#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply clean exact parent worktree at 3e4d1f11}" && pwd)
: "${ANTT:?Point to built checker}"
: "${LEAN:?Point to independent Lean checker}"
test "$(git -C "$base" rev-parse HEAD)" = 3e4d1f11b17e9e471383a7df0f6a50138bd1bf99
out=$(mktemp -d); echo "Receipts: $out"
# Isolated candidate checkout only; the main branch is never edited.
work="$out/variant"
git -C "$root" worktree add --detach "$work" HEAD
trap 'git -C "$root" worktree remove --force "$work"' EXIT
build() {
  local tree=$1 tag=$2 n
  for n in affine range; do
    (cd "$tree/rattle"; bash bootstrap/apple/build.sh --object macos "$here/$n.rt" "$out/$n-$tag.o" > "$out/$n-$tag.log" 2>&1)
  done
  xcrun clang -dynamiclib "$out/affine-$tag.o" "$out/range-$tag.o" -o "$out/$tag.dylib"
}
build "$base" base
original='Range.specialize 3 (Range.specialize 2 (Range.specialize 1 (flatten_chunks chunks)))'
for pass in 1 2 3; do
  cp "$root/rattle/bootstrap/apple/src/Scalar.antt" "$work/rattle/bootstrap/apple/src/Scalar.antt"
  case "$pass" in
    1) replacement='Range.specialize 1 (flatten_chunks chunks)';;
    2) replacement='Range.specialize 2 (Range.specialize 1 (flatten_chunks chunks))';;
    3) replacement="$original";;
  esac
  python3 - "$work/rattle/bootstrap/apple/src/Scalar.antt" "$original" "$replacement" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1]); s=p.read_text();assert s.count(sys.argv[2])==1;p.write_text(s.replace(sys.argv[2],sys.argv[3]))
PY
  build "$work" "pass$pass"
done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/control.rs" -o "$out/rust.dylib"
for mode in dependent throughput; do
    flags=(); if [[ $mode == dependent ]]; then flags=(-DDEPENDENT); fi
    xcrun clang -O3 -Wall -Wextra -Werror "${flags[@]}" "$here/bench.c" -o "$out/$mode"
    : > "$out/$mode.csv"
    for k in 0 1 2 3 4 5; do "$out/$mode" "$k" "$out/base.dylib" "$out/pass1.dylib" "$out/pass2.dylib" "$out/pass3.dylib" "$out/rust.dylib" >> "$out/$mode.csv"; done
done
"$ANTT" check --no-cache "$here/src/Lib.antt"
"$LEAN" "$here/Range.lean"
python3 "$here/mutants.py"
