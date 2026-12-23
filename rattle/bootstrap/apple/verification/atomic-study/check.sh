#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
checker=${ANTT:-"$here/../../../../../antt/target/release/antt"}
[ -x "$checker" ] || { echo "Set ANTT to a built AnTT checker." >&2; exit 2; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
"$checker" check --no-cache "$here/src/Lib.antt"
"$checker" check --no-cache "$here/src/Bridge.antt"
"$checker" check --no-cache "$here/src/History.antt"
# Keep relative mount resolution intact by writing absolute paths only into
# this temporary project. Deliberately flip the acquire/release bit.
mkdir "$work/src"
cp "$here/src/Bridge.antt" "$here/src/History.antt" "$work/src/"
python3 - "$here" "$work" <<'PY'
import json,sys,re
from pathlib import Path
here,work=map(Path,sys.argv[1:])
d=json.loads((here/"antt-project.json").read_text())
d["mounts"]={k:str((here/v).resolve()) for k,v in d["mounts"].items()}
(work/"antt-project.json").write_text(json.dumps(d))
s=(here/"src/Lib.antt").read_text()
s,n=re.subn(r'(pub store64_encode : encode \(store_release a8 0 1\) ≡ some )(\d+)',lambda m:m[1]+str(int(m[2])^0x00400000),s)
assert n==1
(work/"src/Lib.antt").write_text(s)
PY
if "$checker" check --no-cache "$work/src/Lib.antt" > "$work/mutation.log" 2>&1; then
  echo "Wrong machine word was accepted" >&2; exit 1
fi
grep -q 'TypeMismatch.*store64_encode' "$work/mutation.log"
grep -q '41 declaration(s) admitted, 1 rejected, 0 with holes' "$work/mutation.log"
echo "Mutant rejected as expected."
# Restore opcode fixture, corrupt only the source world's published value,
# and ensure the four independent source-vs-machine receipts refuse.
cp "$here/src/Lib.antt" "$work/src/"
python3 - "$work/src/Bridge.antt" <<'PY_MUTANT'
from pathlib import Path
import sys
p=Path(sys.argv[1]);s=p.read_text()
old="number_bytes little_endian size value no_provenance"
assert s.count(old)==1
p.write_text(s.replace(old,"number_bytes little_endian size 0 no_provenance"))
PY_MUTANT
if "$checker" check --no-cache "$work/src/Bridge.antt" > "$work/bridge-mutation.log" 2>&1; then
  echo "Wrong source value accepted" >&2; exit 1
fi
grep -q '5 declaration(s) admitted, 4 rejected, 0 with holes' "$work/bridge-mutation.log"
echo "Source-world mutation rejected as expected."
cp "$here/src/Bridge.antt" "$work/src/"
# A store that publishes bytes but drops the release view must not pass
# the generic source/history proof.
python3 - "$work/src/History.antt" <<'PY_HISTORY'
from pathlib import Path
import sys
p=Path(sys.argv[1]);s=p.read_text()
old="view = history.views tid;"
assert s.count(old)==1
p.write_text(s.replace(old,"view = λ _. false;"))
PY_HISTORY
if "$checker" check --no-cache "$work/src/History.antt" > "$work/history-mutation.log" 2>&1; then
  echo "Release losing its history was accepted" >&2; exit 1
fi
grep -q 'published_release_seen_by_acquirer' "$work/history-mutation.log"
grep -q 'rejected' "$work/history-mutation.log"
echo "Dropped-history mutation rejected as expected."
clang -arch arm64 -c "$here/raw.S" -o "$work/raw.o"
clang -arch arm64 -c "$here/mnem.S" -o "$work/mnem.o"
cmp "$work/raw.o" "$work/mnem.o"
shasum -a 256 "$work/raw.o" "$work/mnem.o"
clang -O3 -arch arm64 -pthread "$here/native.c" "$work/raw.o" -o "$work/native"
"$work/native"
