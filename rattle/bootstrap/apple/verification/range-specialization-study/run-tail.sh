#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
controls=$(cd "${1:?Supply receipts from exact primary study run.sh}" && pwd)
: "${ANTT:?Point to built checker}"
out=$(mktemp -d); echo "Receipts: $out"
for n in affine range tail-ops; do
  (cd "$root/rattle"; bash bootstrap/apple/build.sh --object macos "$here/$n.rt" "$out/$n.o" > "$out/$n.log" 2>&1)
done
xcrun clang -dynamiclib "$out/affine.o" "$out/range.o" -o "$out/tail.dylib"
for mode in dependent throughput; do
    flags=(); if [[ $mode == dependent ]]; then flags=(-DDEPENDENT); fi
    xcrun clang -O3 -Wall -Wextra -Werror "${flags[@]}" "$here/bench.c" -o "$out/$mode"
    : > "$out/$mode.csv"
    for k in 0 1 2 3 4 5; do "$out/$mode" "$k" "$controls/base.dylib" "$controls/pass2.dylib" "$controls/pass3.dylib" "$out/tail.dylib" "$controls/rust.dylib" >> "$out/$mode.csv"; done
done
xcrun clang -O2 -Wall -Wextra -Werror "$here/tail-ops.c" "$out/tail-ops.o" -o "$out/tail-ops"
"$out/tail-ops"
"$ANTT" check --no-cache "$here/src/Lib.antt"
python3 "$here/mutants.py"
