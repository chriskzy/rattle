#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
: "${ANTT:?Set ANTT to built checker}"
base=$(cd "${1:?Supply separate exact baseline worktree at 4aede695c}" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
test "$(git -C "$base" rev-parse HEAD)" = 4aede695cb351c710b9af48575526e918a57d8e4
out=$(mktemp -d)
echo "Receipts: $out"
for mode in immediate raw8 algebra8 raw8-hoist algebra20; do
  case "$mode" in immediate|algebra20) source="$here/$mode.rt";; *) source="$here/../register-loop-study/$mode.rt";; esac
  for variant in base opt; do
    if [[ $variant == base ]]; then tree="$base"; else tree="$root"; fi
    (cd "$tree/rattle"; bash bootstrap/apple/build.sh --object macos "$source" "$out/$mode-$variant.o" > "$out/$mode-$variant.log" 2>&1)
    xcrun clang -dynamiclib "$out/$mode-$variant.o" -o "$out/$mode-$variant.dylib"
  done
done
xcrun clang -O3 "$here/edge.c" -o "$out/edge"
"$out/edge" "$out/immediate-base.dylib" "$out/immediate-opt.dylib"
objs=(); for name in reuse invariant branch_const direct_return no_leak; do
    (cd "$root/rattle"; bash bootstrap/apple/build.sh --object macos "$here/lazy-$name.rt" "$out/lazy-$name.o" > "$out/lazy-$name.log" 2>&1)
    objs+=("$out/lazy-$name.o")
done
xcrun clang -O3 "$here/lazy.c" "${objs[@]}" -o "$out/lazy"; "$out/lazy"
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/kernel.rs" -o "$out/kernel-rust.dylib"
xcrun clang -O3 "$here/kernel.c" -o "$out/kernel"
"$out/kernel" "$out/immediate-base.dylib" "$out/immediate-opt.dylib" "$out/kernel-rust.dylib" > "$out/kernel-results.csv"
for n in 8 20; do
  sed "s/black_box(8u32)/black_box(${n}u32)/" "$here/../register-loop-study/control8.rs" > "$out/control${n}.rs"
  rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$out/control${n}.rs" -o "$out/control${n}.dylib"
done
xcrun clang -O3 "$here/compare.c" -o "$out/compare"
for mode in raw8 algebra8 raw8-hoist; do case "$mode" in raw8) rust=rust_chunk;; algebra8) rust=rust_algebra;; *) rust=rust_hoisted;; esac
  "$out/compare" "$out/$mode-base.dylib" "$out/$mode-opt.dylib" "$out/control8.dylib" "$rust" > "$out/$mode-results.csv"
done
xcrun clang -O3 "$here/compare20-exact.c" -o "$out/compare20"
"$out/compare20" "$out/algebra20-base.dylib" "$out/algebra20-opt.dylib" "$out/control20.dylib" rust_algebra > "$out/algebra20-results.csv"
