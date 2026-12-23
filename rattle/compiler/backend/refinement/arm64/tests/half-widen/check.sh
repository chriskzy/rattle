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
p["name"]="RattleHalfWidenNative"
p["mounts"]={k:str((source/v).resolve()) for k,v in p["mounts"].items()}
(out/"antt-project.json").write_text(json.dumps(p))
PROJECT
cp "$here/emit.antt" "$out/src/Lib.antt"
"$antt" check --no-cache "$out/src/Lib.antt"
for label in scalar vector; do
  "$antt" nf --no-cache "$out/src/Lib.antt" "${label}_words" >"$out/$label.txt"
done
python3 - "$out" <<'WORDS'
import pathlib,re,sys
out=pathlib.Path(sys.argv[1])
sections=[]
for label,count in (("scalar",4),("vector",6)):
    parts=[x.strip() for x in (out/f"{label}.txt").read_text().strip().split("∷")]
    assert parts[-1]=="[]" and len(parts)==count+1 and all(re.fullmatch(r"[0-9]+",x) and 0<int(x)<2**32 for x in parts[:-1]),parts
    sections.append(f".text\n.p2align 2\n.globl _rattle_{label}\n_rattle_{label}:\n"+"".join(f".long {x}\n" for x in parts[:-1]))
(out/"kernels.S").write_text("".join(sections))
WORDS
xcrun clang -mcpu=apple-m4 -c "$out/kernels.S" -o "$out/kernels.o"
rustc -C opt-level=3 -C target-cpu=native --emit=obj "$here/control.rs" -o "$out/rust.o"
# Optional separately checked artifact: supplied openly and labelled as such, never
# treated as proof or successful compilation of the current source compiler.
extra=()
if [ -n "${BASELINE_SOURCE_OBJECT:-}" ]; then
  shasum -a 256 "$BASELINE_SOURCE_OBJECT"
  extra=(-DWITH_SOURCE "$here/../mixed16/widening/split-dispatch.c" "$BASELINE_SOURCE_OBJECT")
fi
xcrun clang -O3 -mcpu=apple-m4 -Wall -Wextra -Werror "$here/native.c" "${extra[@]}" "$out/kernels.o" "$out/rust.o" -o "$out/run"
otool -tvV "$out/kernels.o" >"$out/native.asm"
otool -tvV "$out/rust.o" >"$out/rust.asm"
"$out/run" | tee "$out/native.csv"
echo "Artifacts: $out"
