#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply separate exact prior worktree at 095682632}" && pwd)
test "$(git -C "$base" rev-parse HEAD)" = 0956826320077db69bb84a0479497081b1ded3cc
: "${ANTT:?Set ANTT to built checker}"
out=$(mktemp -d)
echo "Receipts: $out"
power="$here/../power-div-study"
imm="$here/../immediate-arith-study"
for n in div32 div64 div32_edge div32_nonpower rem32 rem64 rem64_edge rem64_nonpower immediate; do
    if [[ $n == immediate ]]; then source="$imm/immediate.rt"; else grep "fn $n(" "$power/div.rt" > "$out/$n.rt"; source="$out/$n.rt"; fi
    for variant in base opt; do
        if [[ $variant == base ]]; then tree="$base"; else tree="$root"; fi
        (cd "$tree/rattle"; bash bootstrap/apple/build.sh --object macos "$source" "$out/$n-$variant.o" > "$out/$n-$variant.log" 2>&1)
        xcrun clang -dynamiclib "$out/$n-$variant.o" -o "$out/$n-$variant.dylib"
    done
done
for n in div32_nonpower rem64_nonpower; do cmp "$out/$n-base.o" "$out/$n-opt.o"; done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$power/div.rt" -o "$out/rust.dylib"
for mode in throughput latency; do
    flags=(); if [[ $mode == latency ]]; then flags=(-DDEPENDENT); fi
    xcrun clang -O3 -Wall -Wextra -Werror -DALL_BASELINES "${flags[@]}" "$power/bench.c" -o "$out/$mode"
    for i in {0..7}; do "$out/$mode" "$i" "$out" "$out/rust.dylib" > "$out/$mode-$i.csv"; done
done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$imm/kernel.rs" -o "$out/imm-rust.dylib"
xcrun clang -O3 "$imm/edge.c" -o "$out/edge"
"$out/edge" "$out/immediate-base.dylib" "$out/immediate-opt.dylib"
xcrun clang -O3 "$imm/kernel.c" -o "$out/imm-throughput"
xcrun clang -O3 "$here/immediate-latency.c" -o "$out/imm-latency"
for mode in throughput latency; do "$out/imm-$mode" "$out/immediate-base.dylib" "$out/immediate-opt.dylib" "$out/imm-rust.dylib" > "$out/immediate-$mode.csv"; done
(cd "$root/rattle"; bash bootstrap/apple/build.sh --object macos "$here/second-argument.rt" "$out/second-argument.o" > "$out/second-argument.log" 2>&1)
xcrun clang -O3 -Wall -Wextra -Werror "$here/second-argument.c" "$out/second-argument.o" -o "$out/second-argument"
"$out/second-argument"
"$ANTT" check --no-cache "$here/src/Lib.antt"
python3 "$here/mutants.py"
