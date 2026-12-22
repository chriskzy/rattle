#!/bin/bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply clean baseline at 026393e60}" && pwd)
pass2=$(cd "${2:?Supply isolated baseline with pass2.patch.b64 decoded and applied}" && pwd)
for tree in "$base" "$pass2"; do test "$(git -C "$tree" rev-parse HEAD)" = 026393e60b842aeea4d87e36cc46fbe9b707d4f4; done
git -C "$base" diff --quiet && git -C "$base" diff --cached --quiet
: "${ANTT:?Set ANTT to built checker}"
out=$(mktemp -d); echo "Receipts: $out"
python3 -c 'import base64,sys; sys.stdout.buffer.write(base64.decodebytes(open(sys.argv[1],"rb").read()))' "$here/pass2.patch.b64" > "$out/pass2.patch"
git -C "$pass2" apply --reverse --check "$out/pass2.patch"
for tag in base chain balanced late; do
  flags=(); case "$tag" in
    base) tree=$base;;
    chain) tree=$root;;
    balanced) tree=$pass2; flags+=(--prefer-latency);;
    late) tree=$root; flags+=(--prefer-latency);;
  esac
  (cd "$tree/rattle"; bash bootstrap/apple/build.sh "${flags[@]}" --object macos "$here/dot.rt" "$out/$tag.o" > "$out/$tag.log" 2>&1)
  xcrun clang -dynamiclib "$out/$tag.o" -o "$out/$tag.dylib"
  codesign --verify --strict "$out/$tag.dylib"
done
for tag in dot dot-tuned dot-tuned-late dot-tuned-late-serial; do
 rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/$tag.rs" -o "$out/$tag.dylib"
done
xcrun clang -O3 -Wall -Wextra -Werror -DARMS=8 "$here/bench.c" -o "$out/bench"
for k in 1 2; do DOT_SEED=$((7654321+k*9384381)) "$out/bench" "$out/base.dylib" "$out/chain.dylib" "$out/balanced.dylib" "$out/late.dylib" "$out/dot.dylib" "$out/dot-tuned.dylib" "$out/dot-tuned-late.dylib" "$out/dot-tuned-late-serial.dylib" > "$out/final-$k.csv"; done
"$ANTT" check --no-cache "$root/rattle/bootstrap/apple/src/Lib.antt"
"$ANTT" check --no-cache "$here/src/Lib.antt"
python3 "$here/mutants.py"
(cd "$root/rattle"; bash bootstrap/apple/build.sh --prefer-latency --object macos "$here/other.rt" "$out/other.o" > "$out/other.log" 2>&1)
