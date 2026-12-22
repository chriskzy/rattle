#!/bin/bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
base=$(cd "${1:?Supply the exact baseline worktree at 3e4d1f11}" && pwd)
test "$(git -C "$base" rev-parse HEAD)" = 3e4d1f11b17e9e471383a7df0f6a50138bd1bf99
git -C "$base" diff --quiet
git -C "$base" diff --cached --quiet

: "${ANTT:?Set ANTT to the built checker}"
export ANTT
out=$(mktemp -d)
echo "Receipts: $out"
"$ANTT" check --no-cache "$root/rattle/bootstrap/apple/src/Lib.antt"
"$ANTT" check --no-cache "$here/src/Lib.antt"
"$ANTT" check --no-cache "$root/rattle/bootstrap/apple/verification/return-coalesce-study/src/Lib.antt"
python3 "$here/mutants.py"
for fixture in ops composed; do
  (cd "$base/rattle"; bash bootstrap/apple/build.sh --object macos "$here/$fixture.rt" "$out/$fixture-base.o" > "$out/$fixture-base.log" 2>&1)
  (cd "$root/rattle"; bash bootstrap/apple/build.sh --object macos "$here/$fixture.rt" "$out/$fixture-default.o" > "$out/$fixture-default.log" 2>&1)
  cmp "$out/$fixture-base.o" "$out/$fixture-default.o"
  (cd "$root/rattle"; bash bootstrap/apple/build.sh --prefer-latency --object macos "$here/$fixture.rt" "$out/$fixture-latency.o" > "$out/$fixture-latency.log" 2>&1)
  (cd "$root/rattle"; bash bootstrap/apple/build.sh --verify --prefer-latency --object macos "$here/$fixture.rt" "$out/$fixture-latency.o" > "$out/$fixture-verify.log" 2>&1)
  for arm in default latency; do xcrun clang -dynamiclib "$out/$fixture-$arm.o" -o "$out/$fixture-$arm.dylib"; done
  rustc -C opt-level=3 -C target-cpu=native --crate-type cdylib --crate-name "${fixture}_oracle" "$here/$fixture.rt" -o "$out/$fixture-rust.dylib"
done
# The proof must check the exact selected bytes; a different policy must fail.
if (cd "$root/rattle"; bash bootstrap/apple/build.sh --verify --object macos "$here/ops.rt" "$out/ops-latency.o" > "$out/wrong-policy.log" 2>&1); then
  echo 'Incorrect default-policy verification accepted latency object' >&2; exit 1
fi
grep -q '1 rejected, 0 with holes' "$out/wrong-policy.log"
if (cd "$root/rattle"; bash bootstrap/apple/build.sh --prefer-latency macos "$here/ops.rt" "$out/invalid-main" > "$out/invalid-main.log" 2>&1); then
  echo 'Latency policy exposed as unsupported main mode' >&2; exit 1
fi
grep -q -- '--prefer-latency currently requires --object or --linked' "$out/invalid-main.log"
xcrun clang -O3 "$here/linked.c" "$out/ops-latency.o" -o "$out/linked-latency"
"$out/linked-latency"
(cd "$root/rattle"; bash bootstrap/apple/build.sh --verify --prefer-latency --linked macos "$here/ops.rt" "$out/linked-latency" > "$out/link-verify.log" 2>&1)
for mode in latency throughput; do
  if [[ $mode == latency ]]; then
    xcrun clang -O3 -DDEPENDENT "$here/bench.c" -o "$out/ops-$mode"
    xcrun clang -O3 -DDEPENDENT "$here/composed.c" -o "$out/composed-$mode"
  else
    xcrun clang -O3 "$here/bench.c" -o "$out/ops-$mode"
    xcrun clang -O3 "$here/composed.c" -o "$out/composed-$mode"
  fi
  "$out/ops-$mode" "$out/ops-default.dylib" "$out/ops-latency.dylib" "$out/ops-rust.dylib" > "$out/ops-$mode.csv"
  "$out/composed-$mode" "$out/composed-default.dylib" "$out/composed-latency.dylib" "$out/composed-rust.dylib" > "$out/composed-$mode.csv"
done
