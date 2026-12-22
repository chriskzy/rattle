#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Verify an already-built strict Apple Stage 0 fixture; no new compilation.
set -euo pipefail
work=$(cd "$1" && pwd)
binary=$(realpath "$2")
test "$(uname -s)" = Darwin && test "$(uname -m)" = arm64
test ! -s "$work/skipped" && test ! -s "$work/stubs"
grep -q '64 declaration(s) admitted, 0 rejected, 0 with holes' "$work/proof.log"
grep -q '9 declaration(s) admitted, 0 rejected, 0 with holes' "$work/image.log"
codesign --verify "$binary"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
set +e
(cd "$out" && "$binary")
rc=$?
set -e
test "$rc" = 37
test -z "$(find "$out" -mindepth 1 -print -quit)"
echo 'Verified native owner, read-only request, snapshot fallback, reusable scratch and cleanup.'
# The actual source acquisition MIR must use its distinct checked descriptor
# sequence; it must not alias the anonymous page intrinsic or raw mmap.
python3 - "$work" <<'PY'
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
providers = []
fallbacks = []
scratch = []
for f in root.glob("Mir*"):
    if f.suffix == ".log":
        continue
    defs = re.split(r"RattleReference.Encoding.BuiltIn.of_code (\d+) ", f.read_text())
    for i in range(1, len(defs), 2):
        ident, body = defs[i:i+2]
        calls = re.findall(r'M\.system_call "([^"]+)"', body)
        if "fchmod" in calls:
            providers.append((ident, body, calls))
        if "pread" in calls and "map_pages" in body:
            fallbacks.append(ident)
        if calls == ["pread", "pread"] and "with_addr" in body and "map_pages" not in body:
            scratch.append((ident, body))
assert len(providers) == 1, "missing or ambiguous private acquisition MIR"
ident, body, calls = providers[0]
assert calls.count("openat") == 2 and calls.count("fstat") >= 4
assert "unlinkat" in calls and "write" in calls and "close" in calls
assert "mmap" not in calls and "map_pages" not in body and "with_exposed_provenance" not in body
assert fallbacks and ident not in fallbacks
assert len(scratch) == 2, "missing or ambiguous caller-scratch and prevalidated tile read MIR"
for scratch_id, scratch_body in scratch:
    assert scratch_id != ident and scratch_id not in fallbacks
    assert "unmap_pages" not in scratch_body and "with_exposed_provenance" not in scratch_body
print(f"Scratch/tile MIR {[i for i, _ in scratch]}: direct and retry pread effects with original pointer provenance, no anonymous map/unmap.")
print(f"Provider MIR {ident}: exclusive create/reopen/unlink/close, no anonymous map or raw mmap; explicit copy fallback {fallbacks}.")
PY
