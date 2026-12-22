#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply exact isolated parent 30274ed4}" && pwd)
: "${ANTT:?Point to built checker}"
test "$(git -C "$base" rev-parse HEAD)" = 30274ed4d7e03e6d7ef7146bbce09fcafb59b153
out=$(mktemp -d)
echo "Receipts: $out"
for tag in base final; do
  if [[ $tag == base ]]; then tree=$base; else tree=$root; fi
  for fixture in morton logic; do
    bash "$tree/rattle/bootstrap/apple/build.sh" --prefer-latency --object macos "$here/$fixture.rt" "$out/$tag-$fixture.o" > "$out/$tag-$fixture.log" 2>&1
    bash "$tree/rattle/bootstrap/apple/build.sh" --object macos "$here/$fixture.rt" "$out/$tag-$fixture-default.o" > "$out/$tag-$fixture-default.log" 2>&1
  done
  xcrun clang -dynamiclib "$out/$tag-morton.o" -o "$out/$tag.dylib"
  codesign --verify --strict "$out/$tag.dylib"
done
for fixture in morton logic; do cmp "$out/base-$fixture-default.o" "$out/final-$fixture-default.o"; done
for variant in idiomatic morton pmull-bench; do rustc --edition=2024 -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/$variant.rs" -o "$out/$variant.dylib"; done
for mode in dependent throughput; do
  flags=(); if [[ $mode == dependent ]]; then flags=(-DDEPENDENT); fi
  xcrun clang -O3 -Wall -Wextra -Werror "${flags[@]}" "$here/bench.c" -o "$out/$mode"
  "$out/$mode" "$out/base.dylib" "$out/final.dylib" "$out/idiomatic.dylib" "$out/morton.dylib" "$out/pmull-bench.dylib" >"$out/$mode.csv"
done
xcrun clang -O3 -Wall -Wextra -Werror "$here/logic.c" "$out/final-logic.o" -o "$out/logic"
"$out/logic"
python3 "$here/generate.py"
"$ANTT" check --no-cache "$here/src/Lib.antt"
if [[ -n "${LEAN:-}" ]]; then "$LEAN" "$here/PMULL.lean"; fi
