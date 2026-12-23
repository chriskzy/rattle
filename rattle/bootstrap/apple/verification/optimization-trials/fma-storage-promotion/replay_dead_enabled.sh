#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
# Opt-in verified Stage0 experiment. Run only an explicitly chosen test
# fixture with its expected native exit. The original checkout is not
# edited; the isolated worktree and proof receipts are retained.
set -euo pipefail
if [[ $# != 5 ]]; then
  echo 'usage: replay_dead_enabled.sh <generated WORK/macos> <fresh worktree> <fresh output> <baseline|auto|auto-full|auto-scalar|auto-all-storage|auto-all-scalars|auto-const-scalars|auto-control-scalars> <antt checker>' >&2
  exit 2
fi
here=$(cd "$(dirname "$0")" && pwd -P)
repo=$(git -C "$here" rev-parse --show-toplevel)
source=$(cd "$1" && pwd -P)
shadow=$(python3 -c 'from pathlib import Path;import sys;print(Path(sys.argv[1]).resolve())' "$2")
out=$(python3 -c 'from pathlib import Path;import sys;print(Path(sys.argv[1]).resolve())' "$3")
variant="$4"; checker=$(python3 -c 'from pathlib import Path;import sys;print(Path(sys.argv[1]).resolve())' "$5")
case "$variant" in baseline|auto|auto-full|auto-scalar|auto-all-storage|auto-all-scalars|auto-const-scalars|auto-control-scalars) ;; *) exit 2 ;; esac
test ! -e "$shadow" && test ! -e "$out" && test -x "$checker"
if [[ -n $(git -C "$repo" status --porcelain --untracked-files=no) ]]; then
  echo 'commit the exact tracked source before opting into an isolated proof replay' >&2
  exit 1
fi
head=$(git -C "$repo" rev-parse HEAD)
git -C "$repo" worktree add --detach "$shadow" "$head"
gate=rattle/bootstrap/backend/src/DeadScanGate.antt
python3 - "$shadow/$gate" <<'PYGATE'
from pathlib import Path
import sys
p=Path(sys.argv[1]);s=p.read_text()
if s.count("enabled = false\n")!=1 or "enabled = true\n" in s:
    raise SystemExit("unexpected default gate; refuse")
p.write_text(s.replace("enabled = false\n","enabled = true\n"))
PYGATE
test "$(git -C "$shadow" diff --name-only)" = "$gate"
cd "$shadow/rattle"
bash bootstrap/mounts/generate.sh
trial="$shadow/rattle/bootstrap/apple/verification/optimization-trials/fma-storage-promotion"
export JOBS=1
bash "$trial/replay_generic.sh" "$source" "$out" main "$variant" "$checker"
printf '%s\n' "$head" > "$out/opt-in-parent"
shasum -a256 "$shadow/$gate" > "$out/opt-in-gate-sha256"
# Source proof and actual signed linked image are checked by replay_generic.
# Do not automatically remove an independently inspectable proof artifact.
