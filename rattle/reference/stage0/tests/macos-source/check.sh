#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
test "$(uname -s)" = Darwin && test "$(uname -m)" = arm64
if (( BASH_VERSINFO[0] < 5 )); then
    echo "Use Bash 5 and put GNU coreutils and sed on PATH." >&2
    exit 2
fi
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
if [[ ! -x "${ANTT:-}" ]]; then echo "Set ANTT to the built executable." >&2; exit 2; fi
export ANTT
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
cp "$here/main.rt" "$out/main.rt"
cp "$root/rattle/bootstrap/apple/core.rt" "$out/core.rt"
printf 'core core.rt\napp main.rt core\n' > "$out/crates"
mkdir -p "$out/bridge/src"
cp "$here/SignedLane.antt" "$out/bridge/src/Lib.antt"
python3 - "$root" "$out/bridge" <<'PROJECT'
import json, pathlib, sys
root, dest = map(pathlib.Path, sys.argv[1:])
base = root / "rattle/compiler/backend/refinement/arm64/tests"
config = json.loads((base / "antt-project.json").read_text())
config["name"] = "RattleSignedLaneBridge"
config["mounts"] = {k: str((base / path).resolve()) for k, path in config["mounts"].items()}
(dest / "antt-project.json").write_text(json.dumps(config))
PROJECT
"$ANTT" check --no-cache "$out/bridge/src/Lib.antt"
export WORK="$out/work" SKIPPED="$out/allow-skipped" UNCOMPILED="$out/allow-uncompiled"
touch "$SKIPPED" "$UNCOMPILED"
cd "$root/rattle"
bash reference/stage0/stage0.sh --unproved --target macos "$out/crates" "$out/plus"
if [[ -s "$WORK/macos/skipped" || -s "$WORK/macos/stubs" ]]; then
    echo "The source smoke must not skip items or emit fallback stubs." >&2
    cat "$WORK/macos/skipped" "$WORK/macos/stubs" >&2
    exit 1
fi
codesign --verify "$out/plus"
status=0
"$out/plus" || status=$?
if [[ "$status" != 37 ]]; then
    echo "Expected native exit 37, got $status" >&2
    exit 1
fi
grep -E 'declaration\(s\) admitted, 0 rejected, 0 with holes' "$WORK/macos/proof.log"
echo "Signed native Mach-O from ordinary Rattle source exited 37."
