#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
antt=${ANTT:-$root/antt/target/release/antt}
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
theorems="$here/../src/PackedCasts.antt"
"$antt" check --no-cache "$theorems"
for sign in signed unsigned; do
  "$antt" nf --no-cache "$theorems" candidate_bytes_$sign > "$out/$sign.txt"
done
python3 - "$out" <<'PY'
import pathlib,sys
out=pathlib.Path(sys.argv[1])
sections=[]
for sign in ("signed","unsigned"):
    parts=[s.strip() for s in (out/f"{sign}.txt").read_text().strip().split("∷")]
    assert parts[-1]=="[]" and len(parts)==21, parts
    code=bytes(int(x) for x in parts[:-1])
    # Synthetic stack activation for the test, not the Rattle function ABI.
    sections.append(f"""
.text
.p2align 2
.globl _candidate_{sign}
_candidate_{sign}:
  stp x29, x30, [sp,#-16]!
  mov x29, sp
  sub sp,sp,#112
  mov x9,x0
  mov x10,x1
  ldr q1,[x9]
  stur q1,[x29,#-80]
  .byte {",".join(str(b) for b in code)}
  ldur q1,[x29,#-96]
  str q1,[x10]
  mov sp,x29
  ldp x29,x30,[sp],#16
  ret
""")
(out/"kernels.S").write_text("".join(sections))
PY
xcrun clang -O2 -mcpu=apple-m4 -fno-vectorize -fno-slp-vectorize -Wall -Wextra -Werror "$here/oracle.c" "$out/kernels.S" -o "$out/check"
"$out/check"
