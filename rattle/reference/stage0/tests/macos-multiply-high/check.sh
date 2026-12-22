#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
test "$(uname -s)" = Darwin && test "$(uname -m)" = arm64
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
: "${ANTT:?Set ANTT to the built checker}"
"$ANTT" check --no-cache "$root/rattle/bootstrap/arm64/proof/src/Decode.antt"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
python3 - "$out" <<'PY'
from pathlib import Path
import sys

out = Path(sys.argv[1])
expected = []
asm = ['.text', '.globl _words', '_words:']

def reg(n):
    return 'xzr' if n == 31 else f'x{n}'

# Model encoding is checked independently against Apple's assembler
# for every register triple, including XZR, and both signednesses.
for unsigned in (False, True):
    for rm in range(32):
        for rn in range(32):
            for rd in range(32):
                asm.append(f"  {'umulh' if unsigned else 'smulh'} {reg(rd)},{reg(rn)},{reg(rm)}")
                expected.append(0x9b407c00 + int(unsigned)*(1<<23) + (rm<<16) + (rn<<5) + rd)
(out/'words.s').write_text('\n'.join(asm)+'\n')
(out/'expected.txt').write_text('\n'.join(f'{w:08x}' for w in expected)+'\n')
PY
xcrun clang -c -arch arm64 "$out/words.s" -o "$out/words.o"
otool -s __TEXT __text "$out/words.o" |
  awk 'NR>2 { for (i=2;i<=NF;i++) print $i }' > "$out/actual.txt"
cmp "$out/expected.txt" "$out/actual.txt"
echo '65536 multiply-high encodings agree with Apple clang.'
cat > "$out/native.s" <<'ASM'
.text
.globl _high_u
_high_u:
  umulh x0,x0,x1
  ret
.globl _high_s
_high_s:
  smulh x0,x0,x1
  ret
ASM
xcrun clang -O3 -Wall -Wextra -Werror -arch arm64 "$here/native.c" "$out/native.s" -o "$out/native"
"$out/native"
