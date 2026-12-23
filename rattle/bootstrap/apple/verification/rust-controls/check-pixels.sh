#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
apple=$(cd "$here/../.." && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
bash "$apple/build.sh" --object macos "$here/../kernel-study/compaction.rt" "$out/compaction.o"
rustc --edition=2021 -D warnings -O -C target-cpu=native -C "link-arg=$out/compaction.o" "$here/pixels.rs" -o "$out/pixels"
"$out/pixels"
if [[ ${ASSEMBLY:-0} = 1 ]]; then
  otool -tvV "$out/compaction.o" | awk '/^_box2x2_compact:/{p=1} p'
  otool -tvV "$out/pixels" | awk '/^__ZN.*rust_box/{p=1} p{print} p && /[[:space:]]ret/{p=0}'
fi
