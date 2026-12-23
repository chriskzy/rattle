#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
test "$(uname -s)" = Darwin && test "$(uname -m)" = arm64
if (( BASH_VERSINFO[0] < 5 )); then echo "Use Bash 5 with GNU tools on PATH." >&2; exit 2; fi
if [[ ! -x "${ANTT:-}" ]]; then echo "Set ANTT to the built executable." >&2; exit 2; fi
if (( $# > 1 )) || [[ ${1:-} != "" && ${1:-} != "--try-scalar" ]]; then exit 2; fi
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
cd "$root/rattle"
export ANTT
for mode in packed scalar; do
    mkdir "$out/$mode-build"
    build="$out/$mode-build"
    cat bootstrap/apple/core.rt reference/stage0/tests/macos-packed-source/extra-core.rt > "$build/core.rt"
    cat >>"$build/core.rt" <<'CORE'
pub mod scalar {
    #[intrinsic = "rounding_cast"]
    pub fn round<T,U>(x: T) -> U;
}
CORE
    cp "$here/$mode.rt" "$build/main.rt"
    printf 'core core.rt\napp main.rt core\n' > "$build/crates"
done
modes=(packed rust rust-neon)
build_mode() {
    local mode=$1 build="$out/$1-build"
    export WORK="$build/work" SKIPPED="$build/allow-skipped" UNCOMPILED="$build/allow-uncompiled"
    touch "$SKIPPED" "$UNCOMPILED"
    if ! time bash reference/stage0/stage0.sh --unproved --target macos "$build/crates" "$out/$mode" >"$build/build.log" 2>&1; then
        tail -n 6 "$build/build.log" | cut -c1-300 >&2
        return 1
    fi
    test ! -s "$WORK/macos/skipped" && test ! -s "$WORK/macos/stubs" || return 1
    codesign --verify "$out/$mode" || return 1
    otool -tvV "$out/$mode" > "$build/disassembly" || return 1
}
build_mode packed
test "$(grep -c 'ucvtf\.4s' "$out/packed-build/disassembly")" = 1
if [[ ${1:-} = --try-scalar ]]; then
    if build_mode scalar && test "$(grep -Ec 'ucvtf[[:space:]]+s[0-9]+' "$out/scalar-build/disassembly")" = 4; then
        modes+=(scalar)
    else
        echo "Scalar Rattle unsupported; excluded from timing."
    fi
fi
rustc -C opt-level=3 -C target-cpu=native "$here/control.rs" -o "$out/rust"
rustc -C opt-level=3 -C target-cpu=native "$here/control-neon.rs" -o "$out/rust-neon"
otool -tvV "$out/rust" > "$out/rust-disassembly"
otool -tvV "$out/rust-neon" > "$out/rust-neon-disassembly"
test "$(grep -Ec 'ucvtf[[:space:]]+s[0-9]+' "$out/rust-disassembly")" = 4
test "$(grep -c 'ucvtf\.4s' "$out/rust-neon-disassembly")" = 1
python3 "$here/measure.py" "$out" "${modes[@]}"
