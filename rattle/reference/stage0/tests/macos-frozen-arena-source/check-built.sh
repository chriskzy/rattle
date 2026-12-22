#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Verify an already-built strict Apple Stage0 arena fixture.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
work=$(cd "$1" && pwd)
binary=$(realpath "$2")
core=$(realpath "$3")
test "$(uname -s)" = Darwin && test "$(uname -m)" = arm64
test ! -s "$work/skipped" && test ! -s "$work/stubs"
grep -q '64 declaration(s) admitted, 0 rejected, 0 with holes' "$work/proof.log"
grep -q '9 declaration(s) admitted, 0 rejected, 0 with holes' "$work/image.log"
codesign --verify --strict "$binary"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
python3 "$here/prepare-core.py" "$root/rattle/bootstrap/apple/core.rt" "$out/expected-core.rt"
cmp "$out/expected-core.rt" "$core"
python3 - "$work" "$binary" <<'PY'
import pathlib,re,struct,subprocess,sys,tempfile
work=pathlib.Path(sys.argv[1]); binary=pathlib.Path(sys.argv[2])
items=(work/'items').read_text().splitlines()
allocations=[]; releases=[]; copies=[]
for f in work.glob('Mir*'):
    if f.suffix=='.log':continue
    defs=re.split(r'RattleReference.Encoding.BuiltIn.of_code (\d+) ',f.read_text())
    for i in range(1,len(defs),2):
        ident,body=defs[i:i+2]
        if not any(f'callee {ident} ' in x for x in items): continue
        calls=re.findall(r'M\.system_call "([^"]+)"',body)
        assert 'mmap' not in calls and 'file_map_readonly_request' not in body
        if 'M.map_pages' in body and not calls and 'M.unmap_pages' not in body:
            allocations.append(ident)
        if 'M.unmap_pages' in body and not calls and 'M.map_pages' not in body:
            releases.append(ident)
        if calls==['pread','pread'] and 'M.map_pages' not in body and 'M.unmap_pages' not in body:
            assert 'with_addr' in body and 'with_exposed_provenance' not in body
            copies.append(ident)
assert len(allocations)==len(releases)==1 and len(copies)==2, (allocations,releases,copies)
for mode in ('scratch','arena'):
    with tempfile.TemporaryDirectory() as d:
        run=subprocess.run([binary,mode],cwd=d,capture_output=True,timeout=60)
        assert run.returncode==37 and len(run.stdout)==24, (mode,run.returncode,run.stdout,run.stderr)
        cpu,wall,total=struct.unpack('<3Q',run.stdout)
        assert cpu>0 and wall>0 and total==2097152, (mode,cpu,wall,total)
        assert not list(pathlib.Path(d).iterdir())
print(f'Native arena allocation {allocations}, release {releases}, and copy transfer/scratch {copies}; exact cases and cleanup passed.')
PY
