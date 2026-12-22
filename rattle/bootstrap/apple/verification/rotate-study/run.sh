#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply clean exact parent at 462b2c483}" && pwd)
: "${ANTT:?Point to built checker}"
test "$(git -C "$base" rev-parse HEAD)" = 462b2c48391d8a84466e25673b637c48033cae50
out=$(mktemp -d); echo "Receipts: $out"
for tag in base final; do
    if [[ $tag == base ]]; then tree=$base; else tree=$root; fi
    (cd "$tree/rattle"; bash bootstrap/apple/build.sh --object macos "$here/rotate.rt" "$out/$tag.o" > "$out/$tag.log" 2>&1)
    xcrun clang -dynamiclib "$out/$tag.o" -o "$out/$tag.dylib"
done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/control.rs" -o "$out/rust.dylib"
for mode in dependent throughput; do
    flags=(); if [[ $mode == dependent ]]; then flags=(-DDEPENDENT); fi
    xcrun clang -O3 -Wall -Wextra -Werror "${flags[@]}" "$here/bench.c" -o "$out/$mode"
    : > "$out/$mode.csv"
    for k in 0 1 2 3 4 5; do "$out/$mode" "$k" "$out/base.dylib" "$out/final.dylib" "$out/rust.dylib" >> "$out/$mode.csv"; done
done
for name in edges-0 edges-1 edges-2 edges-3 edges-4 dynamic; do
    (cd "$root/rattle"; bash bootstrap/apple/build.sh --object macos "$here/$name.rt" "$out/$name.o" > "$out/$name.log" 2>&1)
done
xcrun clang -O2 -Wall -Wextra -Werror "$here/edges.c" "$out"/edges-*.o "$out/dynamic.o" -o "$out/edges"
"$out/edges"
"$ANTT" check --no-cache "$here/src/Lib.antt"
python3 "$here/encodings.py"
python3 "$here/mutants.py"
