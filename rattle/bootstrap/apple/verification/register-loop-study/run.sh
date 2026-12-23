#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
: "${ANTT:?Set ANTT to built checker}"
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
out=$(mktemp -d)
echo "Receipts: $out"
cd "$root/rattle"
for mode in raw8 raw8-hoist algebra8; do
    bash bootstrap/apple/build.sh --object macos "$here/$mode.rt" "$out/$mode.o" > "$out/$mode.log" 2>&1
    xcrun clang -dynamiclib "$out/$mode.o" -o "$out/$mode.dylib"
done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/control8.rs" -o "$out/control8.dylib"
xcrun clang -O3 "$here/compare.c" -o "$out/compare"
"$out/compare" "$out/raw8.dylib" "$out/raw8-hoist.dylib" "$out/control8.dylib" > "$out/compare.csv"
python3 - "$out/compare.csv" <<'PY'
import csv,sys,statistics,collections
v=collections.defaultdict(list)
for k,i,t in csv.reader(open(sys.argv[1])):v[k].append(int(t)/1e6)
for k,x in v.items(): print(k,statistics.median(x),min(x),max(x))
PY
xcrun clang -O3 "$here/compare-algebra.c" -o "$out/compare-algebra"
"$out/compare-algebra" "$out/raw8.dylib" "$out/algebra8.dylib" "$out/control8.dylib" > "$out/compare-algebra.csv"
# Optional build of the fixed chunk boundaries; never turn a refusal into a timed candidate.
if [[ ${1:-} == --bounds ]]; then
  for n in simple63 simple64 simple65 raw16 raw20 raw32 raw; do
    if bash bootstrap/apple/build.sh --object macos "$here/$n.rt" "$out/$n.o" > "$out/$n.log" 2>&1; then echo "$n admitted"; else echo "$n refused"; fi
  done
fi
