#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply separate exact baseline worktree at fe995da08}" && pwd)
test "$(git -C "$base" rev-parse HEAD)" = fe995da0807ff0193d265bdd3244556b1654c383
: "${ANTT:?Set ANTT to built checker}"
out=$(mktemp -d)
echo "Receipts: $out"
for n in div32 div64 div32_edge div32_nonpower rem32 rem64 rem64_edge rem64_nonpower; do
    grep "fn $n(" "$here/div.rt" > "$out/$n.rt"
    for variant in base opt; do
        if [[ $variant == base ]]; then tree="$base"; else tree="$root"; fi
        if (cd "$tree/rattle"; bash bootstrap/apple/build.sh --object macos "$out/$n.rt" "$out/$n-$variant.o" > "$out/$n-$variant.log" 2>&1); then
            # Baseline remainder was refused: a later success changes the comparison protocol.
            if [[ $variant == base && $n == rem* ]]; then echo "Unexpected baseline remainder success" >&2; exit 1; fi
            xcrun clang -dynamiclib "$out/$n-$variant.o" -o "$out/$n-$variant.dylib"
        else
            [[ $variant == base && $n == rem* ]]
            grep -q 'NoProofFound' "$out/$n-$variant.log"
        fi
    done
done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/div.rt" -o "$out/rust.dylib"
for mode in throughput latency; do
    flags=(); if [[ $mode == latency ]]; then flags=(-DDEPENDENT); fi
    xcrun clang -O3 "${flags[@]}" "$here/bench.c" -o "$out/$mode"
    for i in {0..7}; do "$out/$mode" "$i" "$out" "$out/rust.dylib" > "$out/$mode-$i.csv"; done
done
"$ANTT" check --no-cache "$root/rattle/bootstrap/apple/src/Lib.antt"
python3 "$here/mutants.py"
(cd "$root/rattle"; bash bootstrap/apple/build.sh --object macos "$here/extra.rt" "$out/extra.o" > "$out/extra.log" 2>&1)
xcrun clang -O3 -Wall -Wextra -Werror "$here/extra.c" "$out/extra.o" -o "$out/extra"
"$out/extra"
for tree in "$base" "$root"; do
    if (cd "$tree/rattle"; bash bootstrap/apple/build.sh --object macos "$here/dynamic-refused.rt" "$out/dynamic.o" > "$out/dynamic.log" 2>&1); then
        echo "Unexpected dynamic success; update the diagnostic comparison" >&2; exit 1
    fi
    grep -q 'NoProofFound' "$out/dynamic.log"
done
