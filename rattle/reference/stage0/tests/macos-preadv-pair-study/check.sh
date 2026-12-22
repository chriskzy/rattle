#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Path to built AnTT checker}"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
python3 - "$root" "$out" "$here/Pair.antt" <<'PY'
from pathlib import Path
import json,sys
root,out,proof=map(Path,sys.argv[1:]); r=root/'rattle';s=proof.read_text()
mounts={'RattleLinux':'logic/linux/calls','RattleDarwin':'logic/darwin/calls','RattleDarwinProcess':'compiler/backend/refinement/darwin','RattleArm64':'compiler/backend/refinement/arm64','RattleFunction':'compiler/backend/refinement/function','RattleDenotation':'logic/semantics/denotation','RattleIntegers':'logic/semantics/integers','RattleLanguage':'logic/semantics/language','RattleMachine':'logic/semantics/machine','RattleMemory':'logic/semantics/memory','native':'antt/lib/native','std':'antt/lib'}
project={'name':'DarwinPairStudy','mounts':{k:str(r/v) for k,v in mounts.items()},'native-extensions':['nat','char','string']}
mutations={
 'list-alias':('separate descriptors a && separate descriptors b && separate a b','true && separate descriptors b && separate a b'),
 'buffer-alias':('separate descriptors b && separate a b','separate descriptors b && true'),
 'prefix-count':('eqb (length b) (count - size_a)','true'),
 'read-rights':('&& all_read rights list 32','&& true'),
 'write-rights':('all (λ b. all_write rights b.start.address b.size) fp.filled','true'),
}
for k,src in [('control',s)]+[(k,s.replace(a,b,1)) for k,(a,b) in mutations.items()]:
    assert k=='control' or src!=s
    q=out/k;(q/'src').mkdir(parents=True)
    (q/'src/Lib.antt').write_text(src);(q/'antt-project.json').write_text(json.dumps(project))
PY
"$ANTT" check --no-cache "$out/control/src/Lib.antt"
for pair in list-alias:pair_no_alias buffer-alias:pair_no_alias prefix-count:prefixes_exact_count read-rights:host_wrong_list_permissions write-rights:host_wrong_destination_permissions; do
    name=${pair%:*}; theorem=${pair#*:}
    if "$ANTT" check --no-cache "$out/$name/src/Lib.antt" > "$out/$name/log" 2>&1; then
       echo "Mutant accepted: $name" >&2; exit 1
    fi
    grep -Eq "(NoProofFound|TypeMismatch): in \`$theorem\`" "$out/$name/log" || { cat "$out/$name/log"; exit 1; }
    echo "Rejected $name at $theorem."
done
if [[ $(uname -s) == Darwin ]]; then
    rustc -O "$here/native.rs" -o "$out/native"
    "$out/native" "$out/fixture"
fi
