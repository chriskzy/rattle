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
p["name"]="RattleFpArithmeticNative"
p["mounts"]={k:str((source/v).resolve()) for k,v in p["mounts"].items()}
(out/"antt-project.json").write_text(json.dumps(p))
PROJECT
cp "$here/emit.antt" "$out/src/Lib.antt"
"$antt" check --no-cache -j 1 "$out/src/Lib.antt"
for label in add_s sub_s mul_s div_s add_d sub_d mul_d div_d; do
  "$antt" nf --no-cache "$out/src/Lib.antt" "$label" >"$out/$label.txt"
done
python3 - "$out" <<'WORDS'
import pathlib,re,sys
out=pathlib.Path(sys.argv[1]); sections=[]
for label in "add_s sub_s mul_s div_s add_d sub_d mul_d div_d".split():
    parts=[x.strip() for x in (out/f"{label}.txt").read_text().strip().split("∷")]
    assert parts[-1]=="[]" and len(parts)==3 and all(re.fullmatch(r"[0-9]+",x) and 0<int(x)<2**32 for x in parts[:-1]),parts
    sections.append(f".text\n.p2align 2\n.globl _rattle_{label}\n_rattle_{label}:\n"+"".join(f".long {x}\n" for x in parts[:-1]))
(out/"kernel.S").write_text("".join(sections))
WORDS
xcrun clang -mcpu=apple-m4 -c "$out/kernel.S" -o "$out/kernel.o"
rustc -C opt-level=3 -C target-cpu=native --emit=obj "$here/control.rs" -o "$out/rust.o"
xcrun clang -O3 -mcpu=apple-m4 -Wall -Wextra -Werror "$here/native.c" "$out/kernel.o" "$out/rust.o" -o "$out/run"
python3 "$here/oracle.py" "$out/cases.bin"
# Differential formal checks of a frozen stride through the same independent
# native witness set: neither native assembly nor the oracle calls the model.
python3 - "$out" <<'MODEL'
import pathlib,struct,sys
out=pathlib.Path(sys.argv[1])
cases=list(struct.iter_unpack("<QQQQQQ",(out/"cases.bin").read_bytes()))
lines=["from RattleArm64.FpArithmetic use binary_result, plus, minus, times, divide",
       "from RattleIeee.Float use binary32, binary64",
       "from std.Path use refl, ◌≡◌"]
for i,(width,op,a,b,bits,flags) in enumerate(cases[137::271]):
    opname=["plus","minus","times","divide"][op]
    lines.extend([f"pub oracle_{i} : binary_result {opname} binary{width} 0x{a:x} 0x{b:x} ≡ record {{bits = 0x{bits:x}; raised = {flags}}}",
                  f"oracle_{i} = refl"])
(out/"src/Lib.antt").write_text("\n".join(lines)+"\n")
print(f"Generated {len(cases[137::271])} independently predicted model proof comparisons.")
MODEL
"$antt" check --no-cache -j 1 "$out/src/Lib.antt"
"$out/run" "$out/cases.bin"
otool -tvV "$out/kernel.o" >"$out/native.asm"
otool -tvV "$out/rust.o" >"$out/rust.asm"
python3 - "$out" <<'ASM'
import pathlib,re,sys
d=pathlib.Path(sys.argv[1])
def read(path,prefix):
    result={};current=None
    for line in path.read_text().splitlines():
        if line.startswith(prefix):
            current=line.removeprefix(prefix).rstrip(':');result[current]=[]
        elif current and re.match(r'^[0-9a-f]{16}\s',line):
            result[current].append(' '.join(line.split()[1:]))
    return result
a=read(d/"native.asm","_rattle_");b=read(d/"rust.asm","_rust_")
assert len(a)==len(b)==8 and a==b,(a,b)
print("All eight checked native arithmetic leaves match optimized Rust instruction-for-instruction.")
ASM
echo "Receipts: $out"
