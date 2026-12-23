#!/bin/bash
set -euo pipefail
dir=$(cat /tmp/dot-rattled-alias-integrated)
tools=$(cat /tmp/dot-rattle-stage0-tools)
export PATH="$(cat "$tools/path")" ANTT="$(cat /tmp/dot-rattle-fork-current)/antt/target/dot-fast/release/antt" ANTT_CACHE_DIR="$dir/antt-cache" JOBS=1
for revision in candidate baseline; do
  root="$dir/tree"
  [[ "$revision" == candidate ]] || root="$dir/baseline"
  cd "$root/rattle"
  for mode in raw identity cast scalar scalar8 fma; do
    out="$dir/$revision-$mode-build"; mkdir "$out"
    cat bootstrap/apple/core.rt reference/stage0/tests/macos-packed-source/extra-core.rt > "$out/core.rt"
    case "$mode" in
      raw|identity) cp "bootstrap/apple/verification/frame-offset-study/$mode.rt" "$out/main.rt" ;;
      cast) cp bootstrap/apple/verification/source-cast-benchmark/packed.rt "$out/main.rt" ;;
      scalar|scalar8)
        if [[ "$mode" == scalar ]]; then cp bootstrap/apple/verification/source-cast-benchmark/scalar.rt "$out/main.rt"; else cp reference/stage0/tests/macos-scalar-cast/main.rt "$out/main.rt"; fi
        cat >> "$out/core.rt" <<'CORE'
pub mod scalar {
#[intrinsic = "rounding_cast"]
pub fn round<T,U>(x:T)->U;
}
CORE
        ;;
      fma)
        cp reference/stage0/tests/macos-fp-fused/main.rt "$out/main.rt"
        cat >> "$out/core.rt" <<'CORE'
pub mod scalar {
#[intrinsic = "mul_add"]
pub fn fused<T>(a:T,b:T,c:T)->T;
}
CORE
        ;;
    esac
    printf 'core core.rt\napp main.rt core\n' > "$out/crates"
    export WORK="$out/work" SKIPPED="$out/allow-skips" UNCOMPILED="$out/allow-stubs"
    touch "$SKIPPED" "$UNCOMPILED"
    echo "Building $revision $mode"; date -u
    bash reference/stage0/stage0.sh --unproved --target macos "$out/crates" "$dir/$revision-$mode" > "$out/build.log" 2>&1
    test ! -s "$WORK/macos/skipped" && test ! -s "$WORK/macos/stubs"
    codesign --verify "$dir/$revision-$mode"
    otool -tvV "$dir/$revision-$mode" > "$out/disassembly"
    status=0; "$dir/$revision-$mode" || status=$?
    test "$status" = 37
    if [[ "$mode" == scalar8 ]]; then
      for op in scvtf ucvtf; do for fmt in s d; do for width in w x; do
        grep -Eq "$op[[:space:]]+$fmt[0-9]+,[[:space:]]*$width[0-9]+" "$out/disassembly"
      done; done; done
    elif [[ "$mode" == fma ]]; then
      for fmt in s d; do grep -Eq "fmadd[[:space:]]+$fmt[0-9]+,[[:space:]]*$fmt[0-9]+" "$out/disassembly"; done
    fi
    grep 'declaration(s) admitted' "$WORK/macos/proof.log" "$WORK/macos/image.log"
  done
done
