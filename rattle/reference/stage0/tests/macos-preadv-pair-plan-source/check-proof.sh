#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd);root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Path to built AnTT checker}"
source="$here/Proof.antt"
out=$(mktemp -d);trap 'rm -rf "$out"' EXIT
python3 - "$source" "$out" "$root/rattle" <<'PY'
import pathlib,json,sys
p,root,r=map(pathlib.Path,sys.argv[1:]);parent=r/'compiler/backend/refinement/darwin';meta=json.loads((parent/'antt-project.json').read_text());meta['name']='PairPlanQualification';meta['mounts']={k:str((parent/v).resolve()) for k,v in meta['mounts'].items()}
s=p.read_text()
q=root/'control';(q/'src').mkdir(parents=True);(q/'src/Lib.antt').write_text(s);(q/'antt-project.json').write_text(json.dumps(meta))
for k,a,b in [('skip-bound','cond (leb at p.last)','cond true'),('off-by-one','eqb p.last (p.size - p.a - p.b)','eqb p.last (p.size - p.a - p.b + 1)'),('total-cap','leb (p.a + p.b) limit','true'),('source-cap','leb b (limit - a)','true')]:
 q=root/k;(q/'src').mkdir(parents=True);assert a in s
 (q/'src/Lib.antt').write_text(s.replace(a,b,1));(q/'antt-project.json').write_text(json.dumps(meta))
PY
"$ANTT" check --no-cache "$out/control/src/Lib.antt"
for pair in skip-bound:reusable_bounds off-by-one:reusable_bounds total-cap:reusable_bounds source-cap:source_admits_plan; do
  name=${pair%:*};theorem=${pair#*:}
  if "$ANTT" check --no-cache "$out/$name/src/Lib.antt" > "$out/$name/log" 2>&1;then echo "unexpected accepted $name" >&2;exit 1;fi
  grep -q "NoProofFound: in \`$theorem\`" "$out/$name/log";echo "Rejected $name at $theorem."
done
