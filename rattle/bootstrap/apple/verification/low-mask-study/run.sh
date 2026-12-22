#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply exact clean parent 178b5936}" && pwd)
: "${ANTT:?Point to built checker}"
test "$(git -C "$base" rev-parse HEAD)" = 178b593620b646a46a58b1f4cddbe7b86058e867
out=$(mktemp -d); echo "Receipts: $out"
for tag in base final; do
  if [[ $tag == base ]]; then tree=$base; else tree=$root; fi
  bash "$tree/rattle/bootstrap/apple/build.sh" --prefer-latency --object macos "$here/masks.rt" "$out/$tag.o" > "$out/$tag.log" 2>&1
  xcrun clang -dynamiclib "$out/$tag.o" -o "$out/$tag.dylib"
  codesign --verify --strict "$out/$tag.dylib"
  bash "$tree/rattle/bootstrap/apple/build.sh" --prefer-latency --object macos     "$tree/rattle/bootstrap/apple/verification/kernel-study/compaction.rt" "$out/$tag-compaction.o" >"$out/$tag-compaction.log" 2>&1
done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/control.rs" -o "$out/rust.dylib"
for mode in dependent throughput; do
  flags=(); if [[ $mode == dependent ]]; then flags=(-DDEPENDENT); fi
  xcrun clang -O3 -Wall -Wextra -Werror "${flags[@]}" "$here/bench.c" -o "$out/$mode"
  for k in 0 1 2 3 4 5; do "$out/$mode" "$k" "$out/base.dylib" "$out/final.dylib" "$out/rust.dylib" >> "$out/$mode.csv"; done
done
xcrun clang -dynamiclib "$out/base-compaction.o" -o "$out/shift-before.dylib"
xcrun clang -dynamiclib "$out/final-compaction.o" -o "$out/shift-after.dylib"
rustc --edition=2021 -O -C target-cpu=native "$here/../shift-counts/timing.rs" -o "$out/compound"
(cd "$out"; for i in 1 2 3 4 5; do ./compound >>compound-policy.csv; done)
for mode in default policy; do
  flags=(); if [[ $mode == policy ]]; then flags=(--prefer-latency); fi
  bash "$root/rattle/bootstrap/apple/build.sh" "${flags[@]}" --object macos "$here/edges.rt" "$out/$mode-edges.o" > "$out/$mode-edges.log" 2>&1
  xcrun clang -O3 -Wall -Wextra -Werror "$here/edges.c" "$out/$mode-edges.o" -o "$out/$mode-edges"
  "$out/$mode-edges"
done
bash "$root/rattle/bootstrap/apple/build.sh" --object macos "$here/masks.rt" "$out/default.o" > "$out/default.log" 2>&1
for tag in base default; do xcrun llvm-objdump -d "$out/$tag.o" >"$out/$tag.asm"; done
python3 - "$out" <<'PY'
import re, pathlib, sys
root=pathlib.Path(sys.argv[1])
def functions(p):
    out={};name=None
    for line in p.read_text().splitlines():
        m=re.search(r'<([^>]+)>:',line)
        if m: name=m.group(1);out[name]=[]
        a=re.search(r'^\s*[0-9a-f]+:\s+([0-9a-f]{8})\s',line)
        if a and name: out[name].append(a.group(1))
    return out
a,b=map(functions,[root/'base.asm', root/'default.asm'])
for n in ['_m16','_m40','_m63']: assert a[n]==b[n],n
PY
"$ANTT" check --no-cache "$here/src/Lib.antt"
