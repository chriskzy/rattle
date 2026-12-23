#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Verify the compiler-only negative fixture already built in strict mode.
# Never execute unsupported or intermediate binaries.
set -euo pipefail
work=$(cd "$1" && pwd)
output=$2
test ! -e "$output"
grep -q '64 declaration(s) admitted, 0 rejected, 0 with holes' "$work/proof.log"
grep -q 'covers_bodies' "$work/image.log"
python3 - "$work" <<'PY'
import pathlib, re, sys
p=pathlib.Path(sys.argv[1]); defs=[]
for f in p.glob("Mir*"):
    if f.suffix == ".log":
        continue
    chunks=re.split(r'RattleReference.Encoding.BuiltIn.of_code (\d+) ',f.read_text())
    defs.extend((chunks[i],chunks[i+1]) for i in range(1,len(chunks),2)
                if 'M.file_map_readonly_request' in chunks[i+1])
assert len(defs)==1, "reserved intrinsic not emitted uniquely"
ident,body=defs[0]
assert re.search(r'M\.intrinsic M\.file_map_readonly_request \((?:M\.copy \d+ ∷ ){6}\[\]\)',body)
assert 'M.map_pages' not in body and 'M.remap_pages' not in body and 'M.system_call "mmap"' not in body
assert re.search(r'function_item \(callee '+ident+r'\b',(p/'stubs').read_text())
print(f"Frontend emitted dedicated scalar MIR tag in function {ident}; backend stub has no valid body, image proof refused, no output published.")
PY
