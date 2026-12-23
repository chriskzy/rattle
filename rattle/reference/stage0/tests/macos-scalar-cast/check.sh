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
trap 'rc=$?; if (( rc == 0 )); then rm -rf "$out"; else echo "Failed: receipts preserved at $out" >&2; fi' EXIT
python3 - <<'PY'
# Exact integer-only IEEE nearest-even oracle, avoids a binary64→32 double round.
state=0x98765432abcdef01
acc=[0]*8
for _ in range(65536):
    u=state&0xffffffff
    i=u if u<2**31 else u-2**32
    j=state if state<2**63 else state-2**64
    for k,(v,p) in enumerate(((i,24),(u,24),(i,53),(u,53),(j,24),(state,24),(j,53),(state,53))):
        neg=v<0; mag=abs(v); bits=0
        if mag:
            e=mag.bit_length()-1; shift=max(e-p+1,0)
            if shift:
                q,r=divmod(mag,1<<shift); half=1<<(shift-1)
                q+=r>half or (r==half and q%2)
                if q==1<<p: q>>=1; e+=1
            else: q=mag<<(p-1-e)
            bits=(int(neg)<<(31 if p==24 else 63))|((e+(127 if p==24 else 1023))<<(p-1))|(q&((1<<(p-1))-1))
        acc[k]=(acc[k]+bits)&((1<<(32 if p==24 else 64))-1)
    state=(state+0x9e3779b97f4a7c15)&((1<<64)-1)
assert acc==[0x819f5bf7,0xfbd82070,0x8033eb7fb8c00000,0xff7b040f09400000,0x831f19c1,0xfd12a6b4,0x8063e33856f0c3da,0xffa254d6debb63a9],acc
print('Independent integer IEEE reference checksums verified for eight signatures.')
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
for op in scvtf ucvtf; do
  for fmt in s d; do
    for width in w x; do
      grep -Eq "$op[[:space:]]+$fmt[0-9]+,[[:space:]]*$width[0-9]+" "$out/disassembly"
    done
  done
done
rc=0
"$out/scalar" || rc=$?
test "$rc" = 37
echo "Signed source-generated Mach-O: all eight scalar casts, eleven exact edges and 524,288 checked inputs, exit 37."
