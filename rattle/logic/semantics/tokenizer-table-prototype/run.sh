#!/usr/bin/env bash
set -eu
: "${ANTT:?set ANTT to the executable}"
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cp -R "$here/." "$scratch/"
cd "$scratch"
python3 - "$root" <<'MOUNTS'
from pathlib import Path
import json,sys
p=Path("antt-project.json")
cfg=json.loads(p.read_text())
cfg["mounts"]={"std":str(Path(sys.argv[1])/"antt/lib"),"native":str(Path(sys.argv[1])/"antt/lib/native")}
p.write_text(json.dumps(cfg))
MOUNTS
python3 generate.py 32768 64
report() {
  local mod="$1" expected="$2" status=0
  "$ANTT" report --no-cache --no-advice --step-limit 50000000 "src/$mod.antt" >"$mod.json" || status=$?
  python3 - "$mod" "$expected" "$status" <<'PY'
import json,sys
mod, expected, status=sys.argv[1:]
j=json.load(open(f"{mod}.json"))
steps=max((v["steps"]["largest_task"]["kernel"] for v in j["declarations"]),default=0)
print(mod, j["verdict"], len(j["declarations"]), j["counters"]["kernel_steps"], steps)
assert j["verdict"] == expected and (status == "0") == (expected == "accepted")
assert not any(j["holes"].values())
if expected == "step-limit":
    assert steps == 50_000_000
else:
    assert not any(d["errors"] or d["assumed"] for d in j["declarations"])
PY
}
report Direct step-limit
report Chunked accepted
report Pairwise step-limit
report Negatives accepted
if "$ANTT" check --no-cache --step-limit 50000000 src/Forged.antt >Forged.log 2>&1; then
  echo "forged summary was unexpectedly accepted" >&2
  exit 1
fi
grep -q TypeMismatch Forged.log
python3 check_semantics.py
