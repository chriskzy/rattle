#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Path to built AnTT checker}"
source_file="$root/rattle/compiler/backend/refinement/darwin/src/ArenaRead.antt"
"$ANTT" check --no-cache "$source_file"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
python3 - "$root" "$out" "$source_file" <<'PY'
from pathlib import Path
import json, sys
root,out,proof=map(Path,sys.argv[1:]);r=root/'rattle';s=proof.read_text()
project={'name':'ArenaMutation','mounts':{'RattleDarwinProcess':str(r/'compiler/backend/refinement/darwin'),'native':str(r/'antt/lib/native'),'std':str(r/'antt/lib')},'native-extensions':['nat','char','string']}
mutations={'no-clear':('some (reset a)','some a'),'partial-publish':('eqb done requested','true'),'tail-expose':('a.live && ltb i a.length','a.live && ltb i a.capacity'),'capacity':('live_shape a && leb n a.capacity','live_shape a && true')}
for name,(a,b) in mutations.items():
    q=out/name;(q/'src').mkdir(parents=True);assert a in s
    (q/'src/Lib.antt').write_text(s.replace(a,b,1));(q/'antt-project.json').write_text(json.dumps(project))
PY
for pair in no-clear:begin_clears_before_io partial-publish:incomplete_not_published tail-expose:reset_hides capacity:admitted_bounds; do
  name=${pair%:*}; theorem=${pair#*:}
  if "$ANTT" check --no-cache "$out/$name/src/Lib.antt" > "$out/$name/log" 2>&1; then
    echo "Mutant accepted: $name" >&2; exit 1
  fi
  grep -q "NoProofFound: in \`$theorem\`" "$out/$name/log"
  echo "Rejected $name at $theorem."
done
