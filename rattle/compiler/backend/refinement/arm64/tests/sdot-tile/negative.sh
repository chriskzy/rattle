#!/bin/bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
antt=${ANTT:-"$root/antt/target/release/antt"}
out=${OUT:?Run check.sh with OUT first}
trap 'cp "$here/emit.antt" "$out/src/Lib.antt"' EXIT
python3 - "$out" <<'PY'
from pathlib import Path
import sys
out=Path(sys.argv[1]);p=out/"src/Lib.antt"
s=p.read_text();p.write_text(s.replace("vec_dot8 true true 1 0 16","vec_dot8 false true 1 0 16",1))
PY
set +e
"$antt" check --no-cache "$out/src/Lib.antt" > "$out/proof-mutant.log" 2>&1
rc=$?
set -e
test "$rc" -eq 1
grep 'TypeMismatch: in `register_tile_exact`' "$out/proof-mutant.log"
cp "$here/emit.antt" "$out/src/Lib.antt"
python3 - "$out" <<'PY2'
from pathlib import Path
import sys
p=Path(sys.argv[1])/"src/Lib.antt";s=p.read_text()
pre,body=s.split("abbrev movi_leaf : List Instr",1)
p.write_text(pre+"abbrev movi_leaf : List Instr"+body.replace("pair_offset 2 0 4 6","pair_offset 1 0 4 6",1))
PY2
set +e
"$antt" check --no-cache "$out/src/Lib.antt" > "$out/range-mutant.log" 2>&1
rc=$?
set -e
test "$rc" -eq 1
grep -E 'in `callable_exact`' "$out/range-mutant.log" | cut -c1-240
python3 - "$out" <<'PY'
from pathlib import Path
import sys
out=Path(sys.argv[1]);s=(out/"kernel.S").read_text()
pre,leaf=s.split("_rattle_movi:\n")
lines=leaf.splitlines();word=int(lines[5].split()[1])
lines[5]=f".long {word ^ (1<<29)}" # SDOT -> UDOT, independent native negative canary only.
(out/"mutant.S").write_text(pre+"_rattle_movi:\n"+"\n".join(lines)+"\n")
PY
xcrun clang -mcpu=apple-m4 -c "$out/mutant.S" -o "$out/mutant.o"
xcrun clang -O3 -mcpu=apple-m4 "$here/native.c" "$out/mutant.o" "$out/rust.o" -o "$out/native-mutant"
ulimit -c 0
set +e
"$out/native-mutant" > "$out/native-mutant.log" 2>&1
rc=$?
set -e
test "$rc" -eq 134
grep 'Assertion failed: (buf\[j+1\]==exp\[j\])' "$out/native-mutant.log"
