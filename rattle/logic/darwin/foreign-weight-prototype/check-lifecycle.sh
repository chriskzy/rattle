#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
test "$(uname -s)" = Darwin && test "$(uname -m)" = arm64
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
if [[ ! -x "${ANTT:-}" ]]; then echo 'Set ANTT to the built executable.' >&2; exit 2; fi
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/src/FileBacked.antt"
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/tests/src/FileBackedTests.antt"
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/src/FileBackedProcess.antt"
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/tests/src/Lib.antt"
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

# Reject a host accounting mutation charging logical bytes instead of the
# true rounded Darwin page extent. Restore the first mutant's dependency.
cp "$root/rattle/compiler/backend/refinement/darwin/src/FileBacked.antt" "$out/proof-mutant/src/FileBacked.antt"
python3 - "$out/proof-mutant/src/FileBackedProcess.antt" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
s = p.read_text()
old = "ledger = charge_ledger s.process.ledger mapped_bytes (darwin_bytes_for req.length);"
new = "ledger = charge_ledger s.process.ledger mapped_bytes req.length;"
assert s.count(old) == 1
p.write_text(s.replace(old, new))
PY
if "$ANTT" check --no-cache "$out/proof-mutant/src/FileBackedProcess.antt" > "$out/proof-mutant.log" 2>&1; then
    echo "accepted incorrect proof mutation: logical instead of rounded charge" >&2; exit 1
fi
grep -q 'mapping_charges_actual_process_budget\|valid_mapping_updates_exact_rounded_budget' "$out/proof-mutant.log" ||
    { cat "$out/proof-mutant.log" >&2; exit 1; }
echo 'Rejected proof mutation: logical instead of rounded charge.'

# Reject unrelated stale registry generation even when the fd and backing
# identity match. The actual current descriptor epoch is required.
cp "$root/rattle/compiler/backend/refinement/darwin/src/FileBackedProcess.antt" "$out/proof-mutant/src/FileBackedProcess.antt"
python3 - "$out/proof-mutant/src/FileBackedProcess.antt" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
s = p.read_text()
old = "only_if (eqb r.generation backing.generation && F.request_shape backing req) backing"
new = "only_if (F.request_shape backing req) backing"
assert s.count(old) == 1
p.write_text(s.replace(old, new))
PY
if "$ANTT" check --no-cache "$out/proof-mutant/src/FileBackedProcess.antt" > "$out/proof-mutant.log" 2>&1; then
    echo "accepted incorrect proof mutation: stale descriptor epoch" >&2; exit 1
fi
grep -q 'lookup_is_current_descriptor_epoch' "$out/proof-mutant.log" ||
    { cat "$out/proof-mutant.log" >&2; exit 1; }
echo 'Rejected proof mutation: stale descriptor epoch.'

# Source memory boundary uses real allocation provenance and immutable storage.
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/src/FileBackedMemory.antt"
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/tests/src/FileBackedMemoryTests.antt"
cp "$root/rattle/compiler/backend/refinement/darwin/src/FileBackedProcess.antt" "$out/proof-mutant/src/FileBackedProcess.antt"
sed 's/writable = false/writable = true/' "$root/rattle/compiler/backend/refinement/darwin/src/FileBackedMemory.antt" > "$out/proof-mutant/src/FileBackedMemory.antt"
if "$ANTT" check --no-cache "$out/proof-mutant/src/FileBackedMemory.antt" > "$out/proof-mutant.log" 2>&1; then
    echo "accepted incorrect proof mutation: writable file block" >&2; exit 1
fi
grep -q 'file_block_is_not_writable' "$out/proof-mutant.log" || { cat "$out/proof-mutant.log" >&2; exit 1; }
echo 'Rejected proof mutation: writable file block.'

# Mutations must not collapse the dedicated kind into anonymous memory or
# bypass the typed source-world guards.
src="$root/rattle/compiler/backend/refinement/darwin/src/FileBackedMemory.antt"
mutant="$out/proof-mutant/src/FileBackedMemory.antt"
sed 's/new_block (file_pages generation)/new_block RattleMemory.Memory.pages/' "$src" > "$mutant"
# Fully qualify via a local import, so this is a semantic mutation, not a missing name.
sed 's/deallocate, file_pages,/deallocate, pages, file_pages,/;s/new_block RattleMemory.Memory.pages/new_block pages/' "$mutant" > "$mutant.tmp"
mv "$mutant.tmp" "$mutant"
if "$ANTT" check --no-cache "$mutant" > "$out/proof-mutant.log" 2>&1; then
    echo 'accepted anonymous kind mutation' >&2; exit 1
fi
grep -q 'file_block_is_not_anonymous' "$out/proof-mutant.log" || { cat "$out/proof-mutant.log" >&2; exit 1; }
echo 'Rejected proof mutation: anonymous file block kind.'
sed 's/require (not (touches_file memory o))/require true/' "$src" > "$mutant"
if "$ANTT" check --no-cache "$mutant" > "$out/proof-mutant.log" 2>&1; then
    echo 'accepted file exposure mutation' >&2; exit 1
fi
grep -q 'no_file_exposure' "$out/proof-mutant.log" || { cat "$out/proof-mutant.log" >&2; exit 1; }
echo 'Rejected proof mutation: unguarded file exposure.'

# The explicit source event must refuse a read outside the live loan.
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/src/FileBackedWorld.antt"
cp "$root/rattle/compiler/backend/refinement/darwin/src/FileBackedMemory.antt" "$mutant"
world_src="$root/rattle/compiler/backend/refinement/darwin/src/FileBackedWorld.antt"
world_mutant="$out/proof-mutant/src/FileBackedWorld.antt"
sed 's/\&\& ltb index l.length/\&\& true/' "$world_src" > "$world_mutant"
if "$ANTT" check --no-cache "$world_mutant" > "$out/proof-mutant.log" 2>&1; then
    echo 'accepted out-of-loan read mutation' >&2; exit 1
fi
grep -q 'read_stays_inside_loan' "$out/proof-mutant.log" || { cat "$out/proof-mutant.log" >&2; exit 1; }
echo 'Rejected proof mutation: out-of-loan read.'

# Private-backing acquisition is conditional on a witnessed ownership
# registry, never a claim inferred from a stat success alone.
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/src/PinnedProvider.antt"
"$ANTT" check --no-cache "$root/rattle/compiler/backend/refinement/darwin/tests/src/PinnedProviderTests.antt"
cp "$root/rattle/compiler/backend/refinement/darwin/src/FileBackedWorld.antt" "$world_mutant"
provider_src="$root/rattle/compiler/backend/refinement/darwin/src/PinnedProvider.antt"
provider_mutant="$out/proof-mutant/src/PinnedProvider.antt"
sed 's/r.unlink_succeeded \&\& r.writer_close_succeeded/r.unlink_succeeded \&\& true/' "$provider_src" > "$provider_mutant"
if "$ANTT" check --no-cache "$provider_mutant" > "$out/proof-mutant.log" 2>&1; then
  echo 'accepted live-writer provider mutation' >&2; exit 1
fi
grep -q 'accepted_unlinked_and_writer_closed' "$out/proof-mutant.log" || { cat "$out/proof-mutant.log" >&2; exit 1; }
echo 'Rejected proof mutation: private backing published without writer close.'
sed 's/same_file r.first r.reader/true/' "$provider_src" > "$provider_mutant"
if "$ANTT" check --no-cache "$provider_mutant" > "$out/proof-mutant.log" 2>&1; then
  echo 'accepted wrong-inode provider mutation' >&2; exit 1
fi
grep -q 'accepted_identity_stable' "$out/proof-mutant.log" || { cat "$out/proof-mutant.log" >&2; exit 1; }
echo 'Rejected proof mutation: different reopened inode.'

# Six scalar operands cannot bypass exact owner or range checks.
sed 's/\&\& F.request_shape backing req/\&\& true/' "$provider_src" > "$provider_mutant"
if "$ANTT" check --no-cache "$provider_mutant" > "$out/proof-mutant.log" 2>&1; then
  echo 'accepted unchecked scalar mapping request' >&2; exit 1
fi
grep -q 'decoded_request_is_typed' "$out/proof-mutant.log" || { cat "$out/proof-mutant.log" >&2; exit 1; }
echo 'Rejected proof mutation: unchecked scalar file request.'
