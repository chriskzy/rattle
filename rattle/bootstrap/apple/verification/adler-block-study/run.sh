#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Point to verifier}"
export JOBS=${JOBS:-1}
out=$(mktemp -d)
echo "Receipts: $out"
cp "$root/rattle/bootstrap/apple/core.rt" "$out/core.rt"
cp "$here/main.rt" "$out/main.rt"
printf 'core core.rt\napp main.rt core\n' > "$out/crates"
export WORK="$out/work" SKIPPED="$out/allow-skipped" UNCOMPILED="$out/allow-uncompiled"
touch "$SKIPPED" "$UNCOMPILED"
(cd "$root/rattle"; bash reference/stage0/stage0.sh --unproved --target macos "$out/crates" "$out/app" >"$out/build.log" 2>&1)
test ! -s "$WORK/macos/skipped"; test ! -s "$WORK/macos/stubs"
codesign --verify --strict "$out/app"
rustc --edition=2024 -C opt-level=3 -C target-cpu=native "$here/control.rs" -o "$out/rust"
if [[ -n "${LEAN:-}" ]]; then "$LEAN" "$here/Adler.lean"; fi
python3 "$here/measure.py" "$out/app" "$out/rust" > "$out/timings.csv"
