#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
test "$(uname -s)" = Darwin && test "$(uname -m)" = arm64
if (( BASH_VERSINFO[0] < 5 )); then echo "Use Bash 5 and GNU tools on PATH." >&2; exit 2; fi
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Set ANTT to built checker}"
export ANTT
if [ -n "${OUT:-}" ]; then out=$OUT; mkdir "$out"; keep=true
else out=$(mktemp -d); keep=false
fi
trap 'rc=$?; if (( rc != 0 )); then echo "Failed: receipts preserved at $out" >&2; elif "$keep"; then echo "Receipts: $out"; else rm -rf "$out"; fi' EXIT
PYTHONDONTWRITEBYTECODE=1 python3 "$here/oracle.py"

cat "$root/rattle/bootstrap/apple/core.rt" "$here/../macos-packed-source/extra-core.rt" > "$out/core.rt"
cat >> "$out/core.rt" <<'CORE'
pub mod scalar {
#[intrinsic = "mul_add"]
pub fn fused<T>(a:T,b:T,c:T)->T;
}
CORE
cp "$here/main.rt" "$out/main.rt"
printf 'core core.rt\napp main.rt core\n' > "$out/crates"
export WORK="$out/work" SKIPPED="$out/allow-skipped" UNCOMPILED="$out/allow-uncompiled"
touch "$SKIPPED" "$UNCOMPILED"
cd "$root/rattle"
bash reference/stage0/stage0.sh --unproved --target macos "$out/crates" "$out/scalar"
test ! -s "$WORK/macos/skipped" && test ! -s "$WORK/macos/stubs"
grep -E '[0-9]+ declaration\(s\) admitted, 0 rejected, 0 with holes' "$WORK/macos/proof.log"
grep -E '[0-9]+ declaration\(s\) admitted, 0 rejected, 0 with holes' "$WORK/macos/image.log"
mkdir -p "$out/gate/src"
cp "$here/gate.antt" "$out/gate/src/Lib.antt"
python3 - "$root/rattle/bootstrap/arm64/proof" "$out/gate" <<'PROJECT'
import json,pathlib,sys
base,out=map(pathlib.Path,sys.argv[1:]); project=json.loads((base/'antt-project.json').read_text())
project['name']='FpFusedGate'
project['mounts']={k:str((base/v).resolve()) for k,v in project['mounts'].items()}
(out/'antt-project.json').write_text(json.dumps(project))
PROJECT
"$ANTT" check --no-cache "$out/gate/src/Lib.antt"

codesign --verify "$out/scalar"
otool -tvV "$out/scalar" > "$out/disassembly"
for fmt in s d; do grep -Eq "fmadd[[:space:]]+$fmt[0-9]+,[[:space:]]*$fmt[0-9]+" "$out/disassembly"; done
rc=0
"$out/scalar" || rc=$?
test "$rc" = 37
echo "Signed source-generated Mach-O: strict fused multiply-add, twenty-four exact edges and 262,144 checked inputs, exit 37."
