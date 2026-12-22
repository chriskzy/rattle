#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
shopt -s inherit_errexit

here=$(cd "$(dirname "$0")" && pwd)
stage0=$here/../..
source "$stage0/work-inputs.sh"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
mkdir -p "$out/src/sub dir" "$out/work/mac" "$out/work/old" "$out/work/fresh"
manifest=$out/crates
source_file="$out/src/main.rt"
nested="$out/src/sub dir/extra.rt"
echo 'app src/main.rt' > "$manifest"
echo 'fn main() -> u8 { 37 }' > "$source_file"
echo 'fn helper() -> u8 { 1 }' > "$nested"
work=$out/work/mac

refuses() {
  local status=0
  "$@" >"$out/message" 2>&1 || status=$?
  test "$status" = 2
  grep -q 'Use a fresh WORK directory' "$out/message"
}

stage0_guard_work "$work" "$manifest" macos
touch "$work/example-cache"
stage0_guard_work "$work" "$manifest" macos
touch "$out/work/old/known-result"
refuses stage0_guard_work "$out/work/old" "$manifest" macos
SOURCE_BYTES=3000 refuses stage0_guard_work "$work" "$manifest" macos
refuses stage0_guard_work "$work" "$manifest" ios
printf 'app src/main.rt' > "$manifest"
refuses stage0_guard_work "$work" "$manifest" macos
echo 'app src/main.rt' > "$manifest"
mv "$nested" "$nested.saved"
refuses stage0_guard_work "$work" "$manifest" macos
mv "$nested.saved" "$nested"
echo 'fn helper() -> u8 { 2 }' > "$nested"
refuses stage0_guard_work "$work" "$manifest" macos
echo 'fn main() -> u8 { 38 }' > "$source_file"
printf 'previous output\n' > "$out/program"
mkdir "$out/invocation" "$out/work/macos"
cp "$stage0/stage0.sh" "$stage0/work-inputs.sh" "$out/invocation/"
cp "$work/.stage0-sources" "$out/work/macos/.stage0-sources"
WORK="$out/work" refuses bash "$out/invocation/stage0.sh" --unproved --target macos "$manifest" "$out/program"
test "$(cat "$out/program")" = 'previous output'
test -e "$work/example-cache" && test -e "$out/work/old/known-result"
stage0_guard_work "$out/work/fresh" "$manifest" macos
echo 'Stage 0 source identity reuse and refusal checks passed.'
