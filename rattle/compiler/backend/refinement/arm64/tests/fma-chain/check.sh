#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
antt=${ANTT:-"$root/antt/target/release/antt"}
out=${OUT:-$(mktemp -d)}
mkdir -p "$out/src"
python3 - "$here/.." "$out" <<'PROJECT'
import json,pathlib,sys
source,out=map(pathlib.Path,sys.argv[1:])
p=json.loads((source/"antt-project.json").read_text())
p["name"]="RattleFmaChainNative"
p["mounts"]={k:str((source/v).resolve()) for k,v in p["mounts"].items()}
(out/"antt-project.json").write_text(json.dumps(p))
PROJECT
cp "$here/emit.antt" "$out/src/Lib.antt"
"$antt" check --no-cache -j 1 "$out/src/Lib.antt"
for label in baseline_s baseline_d resident_s resident_d; do
  "$antt" nf --no-cache "$out/src/Lib.antt" "$label" >"$out/$label.txt"
done
python3 - "$out" <<'WORDS'
import pathlib,re,sys
out=pathlib.Path(sys.argv[1]); sections=[]
for label in "baseline_s baseline_d resident_s resident_d".split():
    parts=[x.strip() for x in (out/f"{label}.txt").read_text().strip().split("∷")]
    assert parts[-1]=="[]" and len(parts)==(7 if label.startswith("baseline") else 6) and all(re.fullmatch(r"[0-9]+",x) and 0<int(x)<2**32 for x in parts[:-1]),parts
    sections.append(f".text\n.p2align 2\n.globl _{label}\n_{label}:\n"+"".join(f".long {x}\n" for x in parts[:-1]))
(out/"kernel.S").write_text("".join(sections))
WORDS
xcrun clang -mcpu=apple-m4 -c "$out/kernel.S" -o "$out/kernel.o"
rustc -C opt-level=3 -C target-cpu=native --emit=obj "$here/control.rs" -o "$out/rust.o"
xcrun clang -O3 -mcpu=apple-m4 -Wall -Wextra -Werror "$here/native.c" "$out/kernel.o" "$out/rust.o" -o "$out/run"
PYTHONDONTWRITEBYTECODE=1 python3 "$here/oracle.py" "$out/cases.bin"
# Differential formal checks of a frozen stride through the same independent
# native witness set: neither native assembly nor the oracle calls the model.
"$out/run" "$out/cases.bin" | tee "$out/results.txt"
otool -tvV "$out/kernel.o" >"$out/native.asm"
otool -tvV "$out/rust.o" >"$out/rust.asm"
python3 - "$out" <<'SUMMARY'
import json,pathlib,statistics,sys
out=pathlib.Path(sys.argv[1]);d={}
for line in (out/"results.txt").read_text().splitlines():
    if line.startswith("bench,"):
        _,fmt,round,k,x=line.split(",")
        d.setdefault(fmt,{}).setdefault(["baseline","resident","rust"][int(k)],[]).append(float(x))
med={f:{k:statistics.median(v) for k,v in by.items()} for f,by in d.items()}
out.joinpath("summary.json").write_text(json.dumps({"samples_ns_per_chain":d,"median_ns_per_chain":med},indent=2)+"\n")
print(json.dumps(med,indent=2))
SUMMARY
echo "Receipts: $out"
