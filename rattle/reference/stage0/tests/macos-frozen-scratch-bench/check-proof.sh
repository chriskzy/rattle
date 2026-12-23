#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Path to built AnTT checker}"
source_file="$root/rattle/compiler/backend/refinement/darwin/src/ScratchRead.antt"
"$ANTT" check --no-cache "$source_file"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
python3 - "$root" "$out" "$source_file" <<'PY'
from pathlib import Path
import json, sys
root, out, proof = map(Path, sys.argv[1:])
source = proof.read_text()
project = {'name': 'ScratchMutation', 'mounts': {'native': str(root/'antt/lib/native'), 'std': str(root/'antt/lib'), 'RattleDarwinProcess': str(root/'rattle/compiler/backend/refinement/darwin')}, 'native-extensions': ['nat', 'char', 'string']}
mutations = {
    'range': ('leb n (size - at)', 'true'),
    'oversize': ('leb got (count n done)', 'true'),
    'zero-progress': ('ltb 0 got', 'true'),
    'writes-outside': ('cond (leb done i && ltb i (done + got))', 'cond true'),
    'false-first': ('eqb (count n 0) n', 'true'),
}
for name, (before, after) in mutations.items():
    assert source.count(before) == 1
    module = out/name/'src'
    module.mkdir(parents=True)
    (module/'Lib.antt').write_text(source.replace(before, after, 1))
    (module.parent/'antt-project.json').write_text(json.dumps(project))
PY
for pair in range:accepted_range oversize:advance_progress zero-progress:advance_progress writes-outside:preserves_outside_chunk false-first:first_complete_same_as_loop; do
  name=${pair%:*}; rejected=${pair#*:}
  if "$ANTT" check --no-cache "$out/$name/src/Lib.antt" >"$out/$name/log" 2>&1; then
    echo "Mutant accepted: $name" >&2; exit 1
  fi
  grep -q "NoProofFound: in \`$rejected\`" "$out/$name/log"
  echo "Rejected $name at $rejected."
done
