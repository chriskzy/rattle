#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
test "$(uname -s)" = Darwin && test "$(uname -m)" = arm64
if (( BASH_VERSINFO[0] < 5 )); then echo "Use Bash 5 and GNU tools on PATH." >&2; exit 2; fi
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Set ANTT to built checker}"
export ANTT
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
python3 - <<'PY'
import struct
state=0x98765432
acc=[0,0]
for _ in range(65536):
    for i,v in enumerate((state,state if state<2**31 else state-2**32)):
        bits,=struct.unpack('<I',struct.pack('<f',v))
        acc[i]=(acc[i]+bits)&0xffffffff
    state=(state+0x9e3779b9)&0xffffffff
assert acc==[0xfab9b45a,0x02dc1184],acc
print('Independent host IEEE reference checksums verified.')
PY
cat "$root/rattle/bootstrap/apple/core.rt" "$here/../macos-packed-source/extra-core.rt" > "$out/core.rt"
cat >> "$out/core.rt" <<'CORE'
pub mod scalar {
#[intrinsic = "rounding_cast"]
pub fn round<T,U>(x:T)->U;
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
project['name']='ScalarCastGate'
project['mounts']={k:str((base/v).resolve()) for k,v in project['mounts'].items()}
(out/'antt-project.json').write_text(json.dumps(project))
PROJECT
"$ANTT" check --no-cache "$out/gate/src/Lib.antt"

codesign --verify "$out/scalar"
otool -tvV "$out/scalar" > "$out/disassembly"
test "$(grep -Ec 'scvtf[[:space:]]+s[0-9]+' "$out/disassembly")" = 3
test "$(grep -Ec 'ucvtf[[:space:]]+s[0-9]+' "$out/disassembly")" = 3
rc=0
"$out/scalar" || rc=$?
test "$rc" = 37
echo "Signed source-generated Mach-O: both scalar casts, four exact edges and 131,072 checked inputs, exit 37."
