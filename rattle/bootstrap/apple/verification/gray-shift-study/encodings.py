#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
from pathlib import Path
import subprocess, tempfile, re
rows=[]
for bits in (32,64):
    prefix='w' if bits==32 else 'x'
    for rightward in (False,True):
        for count in range(1,bits):
            for dest,left,right in ((0,1,2),(7,3,4),(15,14,13)):
                word=(1<<31 if bits==64 else 0)+0x4a000000+(1<<22 if rightward else 0)+(right<<16)+(count<<10)+(left<<5)+dest
                rows.append((f'eor {prefix}{dest}, {prefix}{left}, {prefix}{right}, {"lsr" if rightward else "lsl"} #{count}',word))
with tempfile.TemporaryDirectory() as tmp:
    s=Path(tmp)/'q.s'; o=Path(tmp)/'q.o'
    s.write_text('.text\n'+'\n'.join(line for line,_ in rows)+'\n')
    subprocess.run(['xcrun','clang','-c',str(s),'-o',str(o)],check=True)
    actual=[int(x,16) for x in re.findall(r'^\s*[0-9a-f]+:\s+([0-9a-f]{8})\s',subprocess.check_output(['xcrun','llvm-objdump','-d',str(o)],text=True),re.M)]
    assert actual==[word for _,word in rows]
    print(f'{len(rows)} exact EOR shifted encoder/Apple assembler comparisons')
