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
p["name"]="RattleDoubleNarrowNative"
p["mounts"]={k:str((source/v).resolve()) for k,v in p["mounts"].items()}
(out/"antt-project.json").write_text(json.dumps(p))
PROJECT
cp "$here/emit.antt" "$out/src/Lib.antt"
"$antt" check --no-cache -j 1 "$out/src/Lib.antt"
"$antt" nf --no-cache "$out/src/Lib.antt" words >"$out/words.txt"
python3 - "$out" <<'WORDS'
import pathlib,re,sys
out=pathlib.Path(sys.argv[1])
parts=[x.strip() for x in (out/"words.txt").read_text().strip().split("∷")]
assert parts[-1]=="[]" and len(parts)==3 and all(re.fullmatch(r"[0-9]+",x) and 0<int(x)<2**32 for x in parts[:-1]),parts
(out/"kernel.S").write_text(".text\n.p2align 2\n.globl _rattle_narrow\n_rattle_narrow:\n"+"".join(f".long {x}\n" for x in parts[:-1]))
WORDS
xcrun clang -mcpu=apple-m4 -c "$out/kernel.S" -o "$out/kernel.o"
rustc -C opt-level=3 -C target-cpu=native --emit=obj "$here/control.rs" -o "$out/rust.o"
xcrun clang -O3 -mcpu=apple-m4 -Wall -Wextra -Werror "$here/native.c" "$out/kernel.o" "$out/rust.o" -o "$out/run"
python3 "$here/oracle.py" "$out/cases.bin"
python3 - "$out" <<'MODEL'
import pathlib,struct,sys
out=pathlib.Path(sys.argv[1]);cases=list(struct.iter_unpack("<QQQ",(out/"cases.bin").read_bytes()))
lines=["from RattleArm64.FpArithmetic use narrow_result","from std.Path use refl, ◌≡◌"]
# All explicit boundary families plus a deterministic stride of random cases.
for i,(a,bits,flags) in enumerate(cases[:5000:7]+cases[5000::4093]):
    lines.extend([f"pub oracle_{i} : narrow_result 0x{a:x} ≡ record {{bits = 0x{bits:x}; raised = {flags}}}",f"oracle_{i} = refl"])
(out/"src/Lib.antt").write_text("\n".join(lines)+"\n")
MODEL
"$antt" check --no-cache -j 1 "$out/src/Lib.antt"
"$out/run" "$out/cases.bin"
otool -s __TEXT __text "$out/kernel.o" >"$out/native.asm"
otool -s __TEXT __text "$out/rust.o" >"$out/rust.asm"
diff <(tail -n +3 "$out/native.asm") <(tail -n +3 "$out/rust.asm")
echo "Native instructions exactly match optimized Rust. Artifacts: $out"
