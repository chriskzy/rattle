#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply clean exact parent worktree at 80f918f5}" && pwd)
: "${ANTT:?Point to built AnTT}"
: "${LEAN:?Point to Lean 4.24.0 checker}"
test "$(git -C "$base" rev-parse HEAD)" = 80f918f5b79ea855e04d05aa798ba80dccc8acc6
out=$(mktemp -d); echo "Receipts: $out"
(cd "$base/rattle"; bash bootstrap/apple/build.sh --object macos "$here/div.rt" "$out/base.o" > "$out/base.log" 2>&1)
(cd "$root/rattle"; bash bootstrap/apple/build.sh --object macos "$here/div.rt" "$out/default.o" > "$out/default.log" 2>&1)
cmp "$out/base.o" "$out/default.o"
(cd "$root/rattle"; bash bootstrap/apple/build.sh --prefer-latency --object macos "$here/div.rt" "$out/final.o" > "$out/final.log" 2>&1)
for arm in base final; do xcrun clang -dynamiclib "$out/$arm.o" -o "$out/$arm.dylib"; done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/control.rs" -o "$out/rust.dylib"
for mode in dependent throughput; do
    flags=(); if [[ $mode == dependent ]]; then flags=(-DDEPENDENT); fi
    xcrun clang -O3 -Wall -Wextra -Werror "${flags[@]}" "$here/bench.c" -o "$out/$mode"
    : > "$out/$mode.csv"
    for k in 0 1 2 3; do "$out/$mode" "$k" "$out/base.dylib" "$out/final.dylib" "$out/rust.dylib" >> "$out/$mode.csv"; done
done
for i in 0 1 2 3 4 5 6 7; do
    (cd "$root/rattle"; bash bootstrap/apple/build.sh --prefer-latency --object macos "$here/family-$i.rt" "$out/family-$i.o" > "$out/family-$i.log" 2>&1)
done
xcrun clang -O2 -Wall -Wextra -Werror "$here/family.c" "$out"/family-*.o -o "$out/family"
"$out/family"
for n in overflow zero; do
    if (cd "$root/rattle"; bash bootstrap/apple/build.sh --prefer-latency --object macos "$here/$n-refused.rt" "$out/$n-refused.o" > "$out/$n-refused.log" 2>&1); then
        echo "unexpectedly accepted unsafe signed $n" >&2; exit 1
    fi
    test ! -f "$out/$n-refused.o"
done
"$ANTT" check --no-cache "$here/src/Lib.antt"
"$LEAN" "$here/../lean-arithmetic-study/BitVector.lean"
python3 "$here/encodings.py"
python3 "$here/mutants.py"
