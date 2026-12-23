#!/bin/bash
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
antt=${ANTT:-"$root/antt/target/release/antt"}
out=${OUT:-$(mktemp -d)}
mkdir -p "$out/src"
python3 - "$here/.." "$out" <<'PY'
import json,pathlib,sys
source,out=map(pathlib.Path,sys.argv[1:])
p=json.loads((source/"antt-project.json").read_text())
p["name"]="RattleSdotTileNative"
p["mounts"]={k:str((source/v).resolve()) for k,v in p["mounts"].items()}
(out/"antt-project.json").write_text(json.dumps(p))
PY
cp "$here/emit.antt" "$out/src/Lib.antt"
"$antt" check --no-cache "$out/src/Lib.antt"
"$antt" nf --no-cache "$out/src/Lib.antt" leaf_words > "$out/words.txt"
"$antt" nf --no-cache "$out/src/Lib.antt" serial_words > "$out/serial.txt"
"$antt" nf --no-cache "$out/src/Lib.antt" xor_words > "$out/xor.txt"
"$antt" nf --no-cache "$out/src/Lib.antt" movi_words > "$out/movi.txt"
python3 - "$out" <<'PY'
import pathlib,re,sys
out=pathlib.Path(sys.argv[1]); sections=[]
for file,name,count in (("words.txt","tile",21),("serial.txt","serial",11),("xor.txt","xor",11),("movi.txt","movi",11)):
    parts=[x.strip() for x in (out/file).read_text().strip().split("∷")]
    assert parts[-1]=="[]" and len(parts)==count+1 and all(re.fullmatch(r"[0-9]+",x) and 0<int(x)<2**32 for x in parts[:-1])
    sections.append(f".text\n.p2align 2\n.globl _rattle_{name}\n_rattle_{name}:\n"+"".join(f".long {x}\n" for x in parts[:-1]))
(out/"kernel.S").write_text("".join(sections))
PY
xcrun clang -mcpu=apple-m4 -c "$out/kernel.S" -o "$out/rattle.o"
rustc -C opt-level=3 -C target-cpu=native --emit=obj "$here/control.rs" -o "$out/rust.o"
xcrun clang -O3 -mcpu=apple-m4 -Wall -Wextra -Werror "$here/native.c" "$out/rattle.o" "$out/rust.o" -o "$out/run"
otool -tvV "$out/rattle.o" > "$out/rattle.asm"
otool -tvV "$out/rust.o" > "$out/rust.asm"
"$out/run" | tee "$out/native.csv"
echo "Artifacts: $out"
