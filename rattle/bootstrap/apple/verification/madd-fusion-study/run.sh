#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply exact parent worktree at 3e4d1f11}" && pwd)
pass2=$(cd "${2:?Supply isolated exact-parent worktree with decoded pass2.patch.b64 applied}" && pwd)
test "$(git -C "$base" rev-parse HEAD)" = 3e4d1f11b17e9e471383a7df0f6a50138bd1bf99
test "$(git -C "$pass2" rev-parse HEAD)" = 3e4d1f11b17e9e471383a7df0f6a50138bd1bf99
out=$(mktemp -d); echo "Receipts: $out"
python3 -c 'import base64,sys; sys.stdout.buffer.write(base64.decodebytes(open(sys.argv[1],"rb").read()))' "$here/pass2.patch.b64" > "$out/pass2.patch"
git -C "$pass2" apply --reverse --check "$out/pass2.patch"
: "${ANTT:?Set ANTT to built checker}"
for variant in base pass2 final; do
 case $variant in base) tree=$base;; pass2) tree=$pass2;; final) tree=$root;; esac
 (cd "$tree/rattle"; bash bootstrap/apple/build.sh --object macos "$here/fuse.rt" "$out/fuse-$variant.o" > "$out/fuse-$variant.log" 2>&1)
 xcrun clang -dynamiclib "$out/fuse-$variant.o" -o "$out/fuse-$variant.dylib"
 for n in bounded split; do
  (cd "$tree/rattle"; bash bootstrap/apple/build.sh --object macos "$here/../lean-arithmetic-study/affine-$n.rt" "$out/affine-$n-$variant.o" > "$out/affine-$n-$variant.log" 2>&1)
  xcrun clang -dynamiclib "$out/affine-$n-$variant.o" -o "$out/affine-$n-$variant.dylib"
 done
done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/fuse-rust.rs" -o "$out/fuse-rust.dylib"
for mode in latency throughput; do
 flags=(); if [[ $mode == latency ]]; then flags=(-DDEPENDENT); fi
 xcrun clang -O3 -Wall -Wextra -Werror "${flags[@]}" "$here/bench.c" -o "$out/$mode"
 "$out/$mode" "$out/fuse-base.dylib" "$out/fuse-pass2.dylib" "$out/fuse-final.dylib" "$out/fuse-rust.dylib" > "$out/$mode.csv"
done
rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib "$here/../lean-arithmetic-study/affine-rust.rs" -o "$out/affine-rust.dylib"
xcrun clang -O3 -Wall -Wextra -Werror "$here/affine-bench.c" -o "$out/affine-bench"
for i in 1 2; do "$out/affine-bench" "$out/affine-bounded-base.dylib" "$out/affine-split-base.dylib" "$out/affine-bounded-pass2.dylib" "$out/affine-split-pass2.dylib" "$out/affine-bounded-final.dylib" "$out/affine-split-final.dylib" "$out/affine-rust.dylib" > "$out/affine-$i.csv"; done
"$ANTT" check --no-cache "$here/src/Lib.antt"
python3 "$here/mutants.py"
