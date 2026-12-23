#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply exact clean parent e1e01ea4c}" && pwd)
: "${ANTT:?Point to built checker}"
test "$(git -C "$base" rev-parse HEAD)" = e1e01ea4c5f3bf740092744b615cee95b542c25d
out=$(mktemp -d); echo "Receipts: $out"
for tag in base final; do
    if [[ $tag == base ]]; then tree=$base; else tree=$root; fi
    (cd "$tree/rattle"; bash bootstrap/apple/build.sh --object macos "$here/shift.rt" "$out/$tag.o" > "$out/$tag.log" 2>&1)
    xcrun clang -dynamiclib "$out/$tag.o" -o "$out/$tag.dylib"
    codesign --verify --strict "$out/$tag.dylib"
done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/control.rs" -o "$out/rust.dylib"
for mode in dependent throughput; do
    flags=(); if [[ $mode == dependent ]]; then flags=(-DDEPENDENT); fi
    xcrun clang -O3 -Wall -Wextra -Werror "${flags[@]}" "$here/bench.c" -o "$out/$mode"
    : > "$out/$mode.csv"
    for k in 0 1 2 3 4 5; do "$out/$mode" "$k" "$out/base.dylib" "$out/final.dylib" "$out/rust.dylib" >> "$out/$mode.csv"; done
done
for name in oob negative; do
  if bash "$root/rattle/bootstrap/apple/build.sh" --object macos "$here/$name.rt" "$out/$name.o" > "$out/$name.log" 2>&1; then
    echo "Unexpected invalid shift success: $name"; exit 1
  fi
  test ! -e "$out/$name.o"
done
bash "$here/../shift-counts/check.sh"
"$ANTT" check --no-cache "$here/src/Lib.antt"
