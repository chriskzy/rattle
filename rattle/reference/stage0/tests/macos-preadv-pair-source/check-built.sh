#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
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
work=pathlib.Path(sys.argv[1]);binary=pathlib.Path(sys.argv[2])
items=(work/'items').read_text().splitlines()
pairs=[]
for f in work.glob('Mir*'):
    if f.suffix=='.log':continue
    defs=re.split(r'RattleReference.Encoding.BuiltIn.of_code (\d+) ',f.read_text())
    for i in range(1,len(defs),2):
        ident,body=defs[i:i+2]
        if not any(f'callee {ident} ' in line for line in items):continue
        calls=re.findall(r'M\.system_call "([^"]+)"',body)
        assert not any(c in calls for c in ('readv','writev','pwritev','mmap')) and 'file_map_readonly_request' not in body
        if 'preadv' in calls:
            assert calls==['preadv'] and 'with_exposed_provenance' not in body
            pairs.append(ident)
assert len(pairs)==1,pairs
for mode in ('scratch','vectored'):
    with tempfile.TemporaryDirectory() as d:
        run=subprocess.run([binary,mode],cwd=d,capture_output=True,timeout=60)
        assert run.returncode==37 and len(run.stdout)==24,(mode,run.returncode,run.stdout,run.stderr)
        cpu,wall,total=struct.unpack('<3Q',run.stdout)
        assert cpu>0 and wall>0 and total==4177920,(mode,cpu,wall,total)
        assert not list(pathlib.Path(d).iterdir())
print(f'Only bounded native preadv MIR callee {pairs}; both exact signed modes and cleanup passed.')
PY
