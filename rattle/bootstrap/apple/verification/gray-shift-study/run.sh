#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply exact pre-Gray parent b1cb1d1f4}" && pwd)
test "$(git -C "$base" rev-parse HEAD)" = b1cb1d1f44eee1e33aed16d560c263a0bc5402c4
: "${ANTT:?Point to native checker}"
out=$(mktemp -d)
echo "Receipts: $out"
for tag in base final; do
  tree=$root; [[ $tag == base ]] && tree=$base
  bash "$tree/rattle/bootstrap/apple/build.sh" --prefer-latency --object macos "$here/gray.rt" "$out/$tag.o" >"$out/$tag.log" 2>&1
  bash "$tree/rattle/bootstrap/apple/build.sh" --object macos "$here/gray.rt" "$out/$tag-default.o" >"$out/$tag-default.log" 2>&1
  xcrun clang -dynamiclib "$out/$tag.o" -o "$out/$tag.dylib"
  codesign --verify --strict "$out/$tag.dylib"
done
cmp "$out/base-default.o" "$out/final-default.o"
rustc --edition=2024 -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/gray.rs" -o "$out/rust.dylib"
# Fresh runs compare the exact parent/final; the first-pass measured
# object was superseded. Duplicate final in that slot unless caller
# supplies the historical pass1 dylib.
pass1=${PASS1_DYLIB:-"$out/final.dylib"}
for mode in dependent throughput; do
  flags=(); if [[ $mode == dependent ]]; then flags=(-DDEPENDENT); fi
  xcrun clang -O3 -Wall -Wextra -Werror "${flags[@]}" "$here/bench.c" -o "$out/$mode"
  "$out/$mode" "$out/base.dylib" "$pass1" "$out/final.dylib" "$out/rust.dylib" >"$out/$mode.csv"
done
bash "$root/rattle/bootstrap/apple/build.sh" --prefer-latency --object macos "$here/controls.rt" "$out/controls.o" >"$out/controls.log" 2>&1
xcrun clang -O3 -Wall -Wextra -Werror "$here/controls.c" "$out/controls.o" -o "$out/controls"
"$out/controls"
python3 "$here/encodings.py"
"$ANTT" check --no-cache "$here/src/Lib.antt"
if [[ -n "${LEAN:-}" ]]; then "$LEAN" "$here/Gray.lean"; fi
