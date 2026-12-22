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
toolroot=$out/toolchain
mkdir -p "$toolroot"/rattle/{reference,bootstrap,compiler,logic,library} \
  "$toolroot"/antt/{lib,port} "$toolroot/model" "$out/shared"
checker=$toolroot/checker
printf '%s\n' '#!/bin/bash' 'exit 1' > "$checker"
chmod +x "$checker"
proof=$toolroot/rattle/bootstrap/proof.antt
printf 'abbrev example = 0\n' > "$proof"
printf 'fn generator() {}\n' > "$toolroot/rattle/compiler/generator.rt"
printf 'model before\n' > "$toolroot/model/Model.antt"
printf 'library before\n' > "$out/shared/Lib.antt"
ln -s "$out/shared/Lib.antt" "$toolroot/rattle/reference/linked.antt"
fingerprint() { stage0_toolchain_identity "$toolroot" "$checker" "$toolroot/model"; }
toolchain=$(fingerprint)

refuses() {
  local status=0
  "$@" >"$out/message" 2>&1 || status=$?
  test "$status" = 2
  grep -q 'Use a fresh WORK directory' "$out/message"
}

stage0_guard_work "$work" "$manifest" macos "$toolchain"
touch "$work/example-cache"
stage0_guard_work "$work" "$manifest" macos "$toolchain"
touch "$out/work/old/known-result"
refuses stage0_guard_work "$out/work/old" "$manifest" macos "$toolchain"
SOURCE_BYTES=3000 refuses stage0_guard_work "$work" "$manifest" macos "$toolchain"
refuses stage0_guard_work "$work" "$manifest" ios "$toolchain"
BATCH_BYTES=123456 refuses stage0_guard_work "$work" "$manifest" macos "$toolchain"
BATCH=123 refuses stage0_guard_work "$work" "$manifest" macos "$toolchain"
# Changes to any producer, proof model, checker, or mounted target invalidate.
for input in "$proof" "$checker" "$toolroot/rattle/compiler/generator.rt" \
  "$toolroot/model/Model.antt" "$out/shared/Lib.antt"; do
  cp -p "$input" "$out/before"
  printf '\nchanged\n' >> "$input"
  updated=$(fingerprint)
  test "$updated" != "$toolchain"
  refuses stage0_guard_work "$work" "$manifest" macos "$updated"
  cat "$out/before" > "$input"
  test "$(fingerprint)" = "$toolchain"
done
# New and removed source paths count, not only changed file contents.
printf 'added\n' > "$toolroot/rattle/reference/added file.antt"
refuses stage0_guard_work "$work" "$manifest" macos "$(fingerprint)"
rm "$toolroot/rattle/reference/added file.antt"
test "$(fingerprint)" = "$toolchain"
mkdir "$toolroot/rattle/build"
printf 'generated\n' > "$toolroot/rattle/build/cached.antt"
test "$(fingerprint)" = "$toolchain"
printf 'app src/main.rt' > "$manifest"
refuses stage0_guard_work "$work" "$manifest" macos "$toolchain"
echo 'app src/main.rt' > "$manifest"
mv "$nested" "$nested.saved"
refuses stage0_guard_work "$work" "$manifest" macos "$toolchain"
mv "$nested.saved" "$nested"
echo 'fn helper() -> u8 { 2 }' > "$nested"
refuses stage0_guard_work "$work" "$manifest" macos "$toolchain"
echo 'fn main() -> u8 { 38 }' > "$source_file"
printf 'previous output\n' > "$out/program"
mkdir "$out/work/macos"
cp "$work/.stage0-sources" "$out/work/macos/.stage0-sources"
# Use the real driver; the stale identity must stop it before any proof/build.
WORK="$out/work" ANTT="$checker" refuses bash "$stage0/stage0.sh" --unproved --target macos "$manifest" "$out/program"
test "$(cat "$out/program")" = 'previous output'
test -e "$work/example-cache" && test -e "$out/work/old/known-result"
stage0_guard_work "$out/work/fresh" "$manifest" macos "$toolchain"
# Publication failure must not erase or truncate the previous image.
if stage0_publish "$out/no-image" "$out/program" 2>/dev/null; then
  echo 'Missing image was unexpectedly published' >&2; exit 1
fi
test "$(cat "$out/program")" = 'previous output'
printf 'proved result\n' > "$out/image"
chmod +x "$out/image"
stage0_publish "$out/image" "$out/program"
cmp "$out/image" "$out/program"
test -x "$out/program"
shopt -s nullglob
temporary_images=("$out"/.stage0-image.*)
test "${#temporary_images[@]}" = 0
if [[ $OSTYPE == darwin* ]]; then
  (
    stage0_lock_work "$work"
    # A second process cannot write this WORK while it is locked;
    # a different WORK remains available.
    if bash -c 'source "$1"; stage0_lock_work "$2"' _ "$stage0/work-inputs.sh" "$work" 2>/dev/null; then
      echo 'Second writer unexpectedly acquired the WORK lock' >&2; exit 1
    fi
    bash -c 'source "$1"; stage0_lock_work "$2"' _ "$stage0/work-inputs.sh" "$out/work/fresh"
  )
  (stage0_lock_work "$work")
fi
echo 'Stage 0 source/toolchain identity, single-writer and publication checks passed.'
