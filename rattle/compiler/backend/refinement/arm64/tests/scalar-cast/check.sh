#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
antt=$root/antt/target/release/antt
if [ -n "${ANTT:-}" ]; then antt=$ANTT; fi
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
mkdir "$out/src"
python3 - "$here/.." "$out" <<'PROJECT'
import json,pathlib,sys
source,out=map(pathlib.Path,sys.argv[1:])
project=json.loads((source/"antt-project.json").read_text())
project["name"]="RattleArmScalarCastNative"
project["mounts"]={k:str((source/v).resolve()) for k,v in project["mounts"].items()}
(out/"antt-project.json").write_text(json.dumps(project))
PROJECT
cp "$here/emit.antt" "$out/src/Lib.antt"
"$antt" check --no-cache "$out/src/Lib.antt"
for label in i32_f32 i32_f64 u32_f32 u32_f64 i64_f32 i64_f64 u64_f32 u64_f64; do
  "$antt" nf --no-cache "$out/src/Lib.antt" "$label" >"$out/$label.txt"
done
python3 - "$out" <<'WORDS'
import pathlib,re,sys
out=pathlib.Path(sys.argv[1])
sections=[]
for label,count in ((label,2) for label in ("i32_f32","i32_f64","u32_f32","u32_f64","i64_f32","i64_f64","u64_f32","u64_f64")):
    parts=[x.strip() for x in (out/f"{label}.txt").read_text().strip().split("∷")]
    if parts[-1]!="[]" or len(parts)!=count+1 or not all(re.fullmatch(r"[0-9]+",x) and 0<int(x)<2**32 for x in parts[:-1]):
        raise SystemExit(f"unexpected word list: {label}")
    sections.append(f".text\n.p2align 2\n.globl _rattle_{label}\n_rattle_{label}:\n"+"".join(f".long {x}\n" for x in parts[:-1]))
(out/"kernels.S").write_text("".join(sections))
WORDS
xcrun clang -mcpu=apple-m4 -c "$out/kernels.S" -o "$out/kernels.o"
xcrun clang -O3 -mcpu=apple-m4 -fno-vectorize -fno-slp-vectorize -Wall -Wextra -Werror "$here/native.c" "$out/kernels.o" -o "$out/run"
"$out/run"

# Rust control is exactly the same two instructions in every typed leaf.
rustc -C opt-level=3 -C target-cpu=native --emit=obj "$here/control.rs" -o "$out/rust.o"
otool -tv "$out/kernels.o" > "$out/checked.asm"
otool -tv "$out/rust.o" > "$out/rust.asm"
python3 - "$out" <<'ASM'
import pathlib,re,sys
out=pathlib.Path(sys.argv[1])
def read(name,prefix):
    lines=(out/name).read_text().splitlines(); result={}; current=None
    for line in lines:
        if line.startswith(prefix):
            current=line.removeprefix(prefix).rstrip(':'); result[current]=[]
        elif current and re.match(r'^[0-9a-f]{16}\s',line):
            result[current].append(' '.join(line.split()[1:]))
    return result
a=read('checked.asm','_rattle_'); b=read('rust.asm','_rust_')
assert len(a)==len(b)==8 and a==b,(a,b)
for name, instr in sorted(a.items()): print(name, '; '.join(instr))
print('All eight encoder-emitted native leaves byte-instruction equivalent to optimized Rust.')
ASM
