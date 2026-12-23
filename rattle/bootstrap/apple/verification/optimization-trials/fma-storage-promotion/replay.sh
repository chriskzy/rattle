#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
# Replay an offline certificate against a preserved Stage0 generated macos
# WORK directory. No production compiler code, checker flags or input source
# are changed. Build only into a fresh isolated output directory.
set -euo pipefail
if [[ $# != 4 ]]; then
  echo 'usage: replay.sh <original generated WORK/macos> <fresh output directory> <first|hot|all|joined|swept|compact|baseline> <antt checker executable>' >&2
  exit 2
fi
here=$(cd "$(dirname "$0")" && pwd -P)
rattle=$(cd "$here/../../../../.." && pwd -P)
original=$(cd "$1" && pwd -P)
out="$2"
variant="$3"
checker="$4"
case "$variant" in first|hot|all|joined|swept|compact|baseline) ;; *) exit 2 ;; esac
test -f "$original/src/Mir125.antt"
test ! -e "$out"
mkdir -p "$out/src"
out=$(cd "$out" && pwd -P)
# The exact fingerprint is checked before any source-image work.
python3 - "$original/src/Mir125.antt" <<'PY'
import hashlib,sys
assert hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest()=="6f2fe10ebffc10d9435c0213fafa8f72af41d318b3c37a6ac5ff0b9307c6e93b"
PY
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
  cp src/Whole.antt src/OriginalWhole.antt
  case "$variant" in
    first) cp "$here/bridge/ActualBridge.antt" src/ActualBridge.antt ;;
    hot) cp "$here/bridge/HotBridge.antt" src/ActualBridge.antt ;;
    all) cp "$here/bridge/AllBridge.antt" src/ActualBridge.antt ;;
    joined) cp "$here/bridge/JoinedBridge.antt" src/ActualBridge.antt ;;
    swept) cp "$here/bridge/SweptBridge.antt" src/ActualBridge.antt ;;
    compact) cp "$here/bridge/CompactBridge.antt" src/ActualBridge.antt ;;
  esac
  cp "$here/bridge/ActualDarwinTransfer.antt" src/
  printf '\npub mod ActualBridge\npub mod OriginalWhole\npub mod ActualDarwinTransfer\n' >> src/Lib.antt
  # This gate proves equivalence to the exact original generated source.
  # It must pass cold before substituting the certified transformed MIR.
  "$checker" check --no-cache -j 1 src/ActualDarwinTransfer.antt > bridge.log 2>&1
  grep -q '3 declaration(s) admitted, 0 rejected, 0 with holes' bridge.log
  cat > src/Whole.antt <<'ANTT'
from Build.OriginalWhole use value as original
from Build.ActualBridge use transformed
from RattleMini.Source use Source
abbrev pub value : Source
value = record original {functions = transformed}
ANTT
fi
"$rattle/bootstrap/assemble.sh" "$out/image" macos > assembly.log 2>&1
test ! -s stubs
grep -q '9 declaration(s) admitted, 0 rejected, 0 with holes' image.log
codesign --verify "$out/image"
rc=0; "$out/image" || rc=$?
test "$rc" = 37
shasum -a256 "$out/image"
otool -tvV "$out/image" > disassembly
