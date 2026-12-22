#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
test "$(uname -s)" = Darwin && test "$(uname -m)" = arm64
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
if [[ ! -x "${ANTT:-}" ]]; then echo 'Set ANTT to the built executable.' >&2; exit 2; fi
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/src/FileBacked.antt"
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/tests/src/FileBackedTests.antt"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
xcrun clang -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined "$here/lifecycle.c" -o "$out/lifecycle"
"$out/lifecycle"

# Native negative controls fail before reading or writing a rejected range.
sed 's/if (simulate_refusal || !s->base || s->lent || token/if (simulate_refusal || !s->base || token/' \
    "$here/lifecycle.c" > "$out/live-release.c"
sed 's/off > s->logical_length || len > s->logical_length - off/off > s->rounded_length || len > s->rounded_length - off/' \
    "$here/lifecycle.c" > "$out/padding.c"
sed 's/key.loan_generation == s->loan_generation/key.loan_generation <= s->loan_generation/' \
    "$here/lifecycle.c" > "$out/stale-loan.c"
for mutant in live-release padding stale-loan; do
    if cmp -s "$here/lifecycle.c" "$out/$mutant.c"; then echo "missing mutation: $mutant" >&2; exit 1; fi
    xcrun clang -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined "$out/$mutant.c" -o "$out/$mutant"
    if "$out/$mutant" > "$out/mutant.log" 2>&1; then echo "accepted incorrect mutation: $mutant" >&2; exit 1; fi
    grep -q '^FAIL line' "$out/mutant.log" || { cat "$out/mutant.log" >&2; exit 1; }
    echo "Rejected native $mutant mutation."
done

# Separate scratch AnTT project: the real module must reject a release while
# a loan is active. Mount the unchanged dependencies by absolute path.
python3 - "$root" "$out" <<'PY'
import json, pathlib, shutil, sys
root, out = map(pathlib.Path, sys.argv[1:])
original = root / "rattle/compiler/backend/refinement/darwin"
scratch = out / "proof-mutant"
shutil.copytree(original / "src", scratch / "src")
config = json.loads((original / "antt-project.json").read_text())
config["mounts"] = {k: str((original / v).resolve()) for k, v in config["mounts"].items()}
(scratch / "antt-project.json").write_text(json.dumps(config))
p = scratch / "src/FileBacked.antt"
s = p.read_text()
old = """  | mapped m ↦ cond (eqb token m.generation && host_success)
      (some (record s { phase = vacant; releases = s.releases + 1 })) none
  | _ ↦ none
]"""
new = """  | mapped m ↦ cond (eqb token m.generation && host_success)
      (some (record s { phase = vacant; releases = s.releases + 1 })) none
  | lent m _ ↦ cond (eqb token m.generation && host_success)
      (some (record s { phase = vacant; releases = s.releases + 1 })) none
  | vacant ↦ none
]"""
assert s.count(old) == 1
p.write_text(s.replace(old, new))
PY
if "$ANTT" check --no-cache "$out/proof-mutant/src/FileBacked.antt" > "$out/proof-mutant.log" 2>&1; then
    echo "accepted incorrect proof mutation: release during loan" >&2; exit 1
fi
grep -q 'no_release_during_loan' "$out/proof-mutant.log" || { cat "$out/proof-mutant.log" >&2; exit 1; }
echo 'Rejected proof mutation: release during loan.'
