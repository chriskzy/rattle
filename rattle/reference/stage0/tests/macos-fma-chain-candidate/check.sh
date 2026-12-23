#!/bin/bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Set ANTT}"
out=${OUT:-$(mktemp -d)}
mkdir -p "$out/src"
python3 - "$root/rattle/bootstrap/arm64/proof" "$out" <<'PY'
import json,pathlib,sys
base,out=map(pathlib.Path,sys.argv[1:]);p=json.loads((base/"antt-project.json").read_text())
p["name"]="FmaChainFrameCandidate";p["mounts"]={k:str((base/v).resolve()) for k,v in p["mounts"].items()}
(out/"antt-project.json").write_text(json.dumps(p))
PY
cp "$here/emit.antt" "$out/src/Lib.antt"
"$ANTT" check --no-cache -j 1 "$out/src/Lib.antt"
for label in baseline_s baseline_d resident_s resident_d compact_s compact_d; do
 "$ANTT" nf --no-cache "$out/src/Lib.antt" "$label" >"$out/$label.txt"
done
python3 - "$out" <<'PY'
import pathlib,sys
out=pathlib.Path(sys.argv[1]);lines=[]
for label in ("baseline_s","baseline_d","resident_s","resident_d","compact_s","compact_d"):
    parts=[x.strip() for x in (out/f"{label}.txt").read_text().strip().split("∷")]
    assert parts[-1]=="[]" and len(parts)==(73 if label.startswith("baseline") else 65 if label.startswith("resident") else 41),parts
    words=bytes(map(int,parts[:-1]))
    lines += [f".text\n.p2align 2\n.globl _{label}\n_{label}:",
        "stp x29,x30,[sp,#-16]!", "add x29,x0,#64"]
    lines.extend(".long "+str(int.from_bytes(words[i:i+4],"little")) for i in range(0,len(words),4))
    lines += ["ldp x29,x30,[sp],#16", "ret"]
(out/"kernel.S").write_text("\n".join(lines)+"\n")
PY
xcrun clang -mcpu=apple-m4 -c "$out/kernel.S" -o "$out/kernel.o"
rustc -C opt-level=3 -C target-cpu=native --emit=obj "$here/control.rs" -o "$out/rust.o"
xcrun clang -O3 -mcpu=apple-m4 -Wall -Wextra -Werror "$here/native.c" "$out/kernel.o" "$out/rust.o" -o "$out/run"
PYTHONDONTWRITEBYTECODE=1 python3 "$root/rattle/compiler/backend/refinement/arm64/tests/fma-chain/oracle.py" "$out/cases.bin"
"$out/run" "$out/cases.bin" | tee "$out/results.txt"
otool -tvV "$out/kernel.o" >"$out/native.asm"
otool -tvV "$out/rust.o" >"$out/rust.asm"
python3 - "$out" <<'PY'
import json,pathlib,statistics,sys
out=pathlib.Path(sys.argv[1]);d={}
for line in (out/"results.txt").read_text().splitlines():
    if line.startswith("bench,"):
        _,fmt,r,k,dep,x=line.split(",");fmt+=("_dependent" if dep=="1" else "_independent")
        d.setdefault(fmt,{}).setdefault(["baseline","resident","compact","rust"][int(k)],[]).append(float(x))
med={f:{k:statistics.median(v) for k,v in by.items()} for f,by in d.items()}
(out/"summary.json").write_text(json.dumps({"samples_ns_per_chain":d,"median_ns_per_chain":med},indent=2)+"\n")
print(json.dumps(med,indent=2))
PY
echo "Receipts: $out"
