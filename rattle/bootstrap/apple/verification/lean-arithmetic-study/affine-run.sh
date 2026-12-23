#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Set ANTT to built checker}"
: "${LEAN:?Set LEAN to official checker}"
out=$(mktemp -d); echo "Receipts: $out"
bash "$here/check.sh"
for n in bounded split; do
 (cd "$root/rattle"; bash bootstrap/apple/build.sh --object macos "$here/affine-$n.rt" "$out/affine-$n.o" > "$out/affine-$n.log" 2>&1)
 xcrun clang -dynamiclib "$out/affine-$n.o" -o "$out/affine-$n.dylib"
done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/affine-rust.rs" -o "$out/affine-rust.dylib"
xcrun clang -O3 -Wall -Wextra -Werror "$here/affine.c" -o "$out/affine"
for i in 1 2; do "$out/affine" "$out/affine-bounded.dylib" "$out/affine-split.dylib" "$out/affine-rust.dylib" > "$out/affine-results-$i.csv"; done
