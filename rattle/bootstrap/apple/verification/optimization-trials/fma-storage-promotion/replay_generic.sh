#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
# Discover and replay a verified private-FP promotion from preserved Stage0
# WORK directory. No production compiler code, checker flags or input source
# are changed. Build only into a fresh isolated output directory.
set -euo pipefail
if [[ $# != 5 ]]; then
  echo 'usage: replay_generic.sh <generated WORK/macos> <fresh output> <closed function id|main> <baseline|auto|auto-full|auto-scalar|auto-all-storage|auto-all-scalars|auto-const-scalars|auto-control-scalars> <antt checker>' >&2
  exit 2
fi
here=$(cd "$(dirname "$0")" && pwd -P)
rattle=$(cd "$here/../../../../.." && pwd -P)
original=$(cd "$1" && pwd -P)
out="$2"
id="$3"
variant="$4"
checker="$5"
if [[ "$id" == main ]]; then
  id=$(python3 - "$original/src/Whole.antt" <<'PYMAIN'
import re,sys
s=open(sys.argv[1]).read()
found=re.findall(r"\bBuiltIn Definers (\d+) \(",s)
assert len(found)==1,"unknown/ambiguous generated main function"
print(found[0])
PYMAIN
)
fi
[[ "$id" =~ ^[0-9]+$ ]]
case "$variant" in baseline|auto|auto-full|auto-scalar|auto-all-storage|auto-all-scalars|auto-const-scalars|auto-control-scalars) ;; *) exit 2 ;; esac
test ! -e "$out"
mkdir -p "$out/src"
out=$(cd "$out" && pwd -P)
cp "$original/src/"*.antt "$out/src/"
cp "$original/antt-project.json" "$out/"
# Preserve the reference front-end static ordering, including unreachable statics.
if [[ -f "$original/statics" ]]; then cp "$original/statics" "$out/"; fi
# Generated WORK mounts must target this isolated Rattle checkout. The
# caller must have run the standard bootstrap mounts/generate.sh first.
python3 - "$out/antt-project.json" "$here" "$rattle" <<'PY'
import json,sys,os
from pathlib import Path
p=Path(sys.argv[1]); s=json.loads(p.read_text()); here=Path(sys.argv[2]); root=Path(sys.argv[3])
mounts=s["mounts"]
old=Path(mounts["RattleStage0"]).resolve().parents[2]
# Use lexical path normalization, not target symlink resolution (the
# checkout's rattle/antt points to a sibling of rattle).
for k,v in list(mounts.items()):
    path=Path(os.path.normpath(v))
    if str(path).startswith("/tmp/"):
        path=Path("/private"+str(path))
    try: relative=path.relative_to(old)
    except ValueError: continue
    mounts[k]=str(root.parent/relative)
mounts.update(FmaStoragePromotion=str(here),
    RattleMirOptimizer=str(root/"compiler/backend/passes/common/theory"),
    RattleTables=str(root/"compiler/backend/abi/tables/model"),
    RattleBehavior=str(root/"compiler/backend/refinement/behavior"))
p.write_text(json.dumps(s,indent=2)+"\n")
PY
cd "$out"
export ANTT="$checker"
export JOBS=1
if [[ "$variant" != baseline ]]; then
  # Locate the exact generated typed source function, rather than a fixed
  # fixture name/ID. The separate whole-program proof checks its identity.
  python3 - "$out/src" "$id" "$out/mir-path" <<'PYGEN'
from pathlib import Path
import re,sys
src=Path(sys.argv[1]); id=int(sys.argv[2])
marker=re.compile(r"RattleReference\.Encoding\.BuiltIn\.of_code "+str(id)+r"\s+record \{generics")
found=[p for p in src.glob("Mir*.antt") if marker.search(p.read_text())]
assert len(found)==1, "missing/ambiguous generated function"
Path(sys.argv[3]).write_text(str(found[0]))
PYGEN
  storage_args=()
  if [[ "$variant" == auto-all-storage || "$variant" == auto-all-scalars || "$variant" == auto-const-scalars || "$variant" == auto-control-scalars ]]; then storage_args+=(--all-scalars); fi
  python3 "$here/discover_generic.py" "$(cat "$out/mir-path")" "$id" "$out/discovery" "${storage_args[@]}"
  state=$(python3 - "$out/discovery/receipt.json" <<'PYGEN'
import json,sys
print(json.load(open(sys.argv[1]))["status"])
PYGEN
)
  if [[ "$state" == candidate ]]; then
    project="$out/discovery"
    template="$here/bridge/AllBridge.antt"
    stage=promotion
    if [[ "$variant" == auto-full || "$variant" == auto-scalar || "$variant" == auto-all-scalars || "$variant" == auto-const-scalars || "$variant" == auto-control-scalars ]]; then
      args=()
      if [[ "$variant" == auto-scalar ]]; then args+=(--scalar); fi
      if [[ "$variant" == auto-all-scalars || "$variant" == auto-const-scalars || "$variant" == auto-control-scalars ]]; then args+=(--all-scalar-ops); fi
      if [[ "$variant" == auto-const-scalars || "$variant" == auto-control-scalars ]]; then args+=(--constant-ops); fi
      if [[ "$variant" == auto-control-scalars ]]; then args+=(--control-facts); fi
      python3 "$here/discover_pipeline_generic.py" "$project" "$out/pipeline" "${args[@]}"
      pipe_state=$(python3 - "$out/pipeline/pipeline-receipt.json" <<'PYGEN'
import json,sys
print(json.load(open(sys.argv[1]))["status"])
PYGEN
)
      if [[ "$pipe_state" == candidate ]]; then
        project="$out/pipeline"
        template="$here/bridge/CompactBridge.antt"
        stage=full
        if [[ "$variant" == auto-scalar ]]; then stage=scalar; fi
        if [[ "$variant" == auto-all-scalars || "$variant" == auto-const-scalars || "$variant" == auto-control-scalars ]]; then stage=all-scalar; fi
        if [[ "$variant" == auto-const-scalars || "$variant" == auto-control-scalars ]]; then stage=const-scalar; fi
        if [[ "$variant" == auto-control-scalars ]]; then stage=control-scalar; fi
      else
        stage=promotion-fallback
      fi
    fi
    cp src/Whole.antt src/OriginalWhole.antt
    python3 - "$template" src/ActualBridge.antt "$id" "$out/antt-project.json" "$project" <<'PYGEN'
from pathlib import Path
import json,re,sys
s=Path(sys.argv[1]).read_text()
s=s.replace("FmaStoragePromotion.ActualWholePromotion use old","FmaGenericPromotion.Source use old")
s=s.replace("FmaStoragePromotion.AllWhole use new_body, actual_pass","FmaGenericPromotion.Promotion use new_body, actual_pass")
s=s.replace("FmaStoragePromotion.AllLayout use more","FmaGenericPromotion.Layout use more")
for a,b in [('JoinedWhole','Joined'),('PropagatedWhole','Propagated'),('SweptWhole','Swept'),('CompactWhole','Compact')]:
    s=s.replace("FmaStoragePromotion."+a,"FmaGenericPromotion."+b)
s=re.sub(r"\b126\b",str(int(sys.argv[3])),s)
Path(sys.argv[2]).write_text(s)
p=Path(sys.argv[4]);j=json.loads(p.read_text());j["mounts"]["FmaGenericPromotion"]=sys.argv[5]
p.write_text(json.dumps(j,indent=2)+"\n")
PYGEN
    cp "$here/bridge/ActualDarwinTransfer.antt" src/
    printf '\npub mod ActualBridge\npub mod OriginalWhole\npub mod ActualDarwinTransfer\n' >> src/Lib.antt
    # Cold actual source semantic identity + whole-program transfer gate.
    # A rejected candidate never reaches native compilation.
    "$checker" check --no-cache -j 1 src/ActualDarwinTransfer.antt > bridge.log 2>&1
    grep -q '3 declaration(s) admitted, 0 rejected, 0 with holes' bridge.log
    cat > src/Whole.antt <<'ANTT'
from Build.OriginalWhole use value as original
from Build.ActualBridge use transformed
from RattleMini.Source use Source
abbrev pub value : Source
value = record original {functions = transformed}
ANTT
    printf 'selected-verified:%s\n' "$stage" > selection
  else
    # No qualifying shape, or unsupported closed body: original unchanged.
    printf 'fallback-original:%s\n' "$state" > selection
  fi
else
  printf 'baseline-original\n' > selection
fi
"$rattle/bootstrap/assemble.sh" "$out/image" macos > assembly.log 2>&1
test ! -s stubs
grep -q '9 declaration(s) admitted, 0 rejected, 0 with holes' image.log
codesign --verify "$out/image"
rc=0; "$out/image" || rc=$?
printf "%s\n" "$rc" > native-exit
test "$rc" = "${EXPECTED_EXIT:-37}"
shasum -a256 "$out/image"
otool -tvV "$out/image" > disassembly
