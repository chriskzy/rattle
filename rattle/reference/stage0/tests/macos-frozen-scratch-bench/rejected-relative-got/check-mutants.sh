#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Use only in an isolated tree with runtime.patch.gz applied.
set -euo pipefail
: "${ANTT:?Path to AnTT checker}"
root=$(git rev-parse --show-toplevel)
source="$root/rattle/bootstrap/arm64/backend/src/GotAddress.antt"
"$ANTT" check --no-cache "$source"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
python3 - "$root" "$out" "$source" <<'PY'
from pathlib import Path
import json, sys
root, out, source=map(Path,sys.argv[1:]);r=root/'rattle'
s=source.read_text();project={'name':'GotMutant','mounts':{'RattleMiniArm64':str(r/'bootstrap/arm64/backend'),'RattleMini':str(r/'bootstrap/backend'),'RattleArm64':str(r/'compiler/backend/refinement/arm64'),'std':str(r/'antt/lib'),'native':str(r/'antt/lib/native')},'native-extensions':['nat','char','string']}
mutations={'positive':('ltb (target - here) (2 ^ 20)','true'),'negative':('leb (here - target) (2 ^ 20)','true'),'skip':('++ jump 36 ++ pad_nine','++ jump 32 ++ pad_nine'),'padding':('p ++ p ++ p ++ p ++ p ++ p ++ p ++ p ++ p','p ++ p ++ p ++ p ++ p ++ p ++ p ++ p')}
for name,(a,b) in mutations.items():
    module=out/name/'src';module.mkdir(parents=True);assert a in s
    (module/'Lib.antt').write_text(s.replace(a,b,1));(module.parent/'antt-project.json').write_text(json.dumps(project))
PY
for pair in positive:displacement_roundtrips negative:displacement_roundtrips skip:actual_near_sequence padding:near_got_size; do
  name=${pair%:*}; theorem=${pair#*:}
  if "$ANTT" check --no-cache "$out/$name/src/Lib.antt" >"$out/$name/log" 2>&1; then
    echo "Mutant accepted: $name" >&2; exit 1
  fi
  grep -q "in \`$theorem\`" "$out/$name/log"
  echo "Rejected $name at $theorem."
done
