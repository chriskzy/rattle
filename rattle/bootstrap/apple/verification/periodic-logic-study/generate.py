#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Reproduce finite decoder checks and cross-check exact ARM words against assembler."""
from pathlib import Path
import subprocess, tempfile, re
here=Path(__file__).parent
lanes=[2,4,8,16,32,64]
rows=[]
proofs=['-- SPDX-License-Identifier: LicenseRef-MITNC-1.0\n',
'from Prim.Native.Nat use bit_and, bit_or, bit_xor\n',
'use RattleApple.Arm64 as A64\nfrom std.Bool use false, true\nfrom std.Option use some\nfrom std.Path use ◌≡◌, refl\n']
for bits in (32,64):
  wide='true' if bits==64 else 'false';prefix='x' if bits==64 else 'w'
  for lane in lanes:
    if lane>bits:continue
    for run in range(1,lane):
      mask=((1<<bits)-1)//((1<<lane)-1)*((1<<run)-1)
      for opcode,op in enumerate(('and','orr','eor')):
        fn=('bit_and','bit_or','bit_xor')[opcode]
        for dest,src in ((0,1),(7,3),(15,14)):
          word=(1<<31 if bits==64 else 0)+0x12000000+(opcode<<29)+((1<<22) if lane==64 else 0)+(((0 if lane==64 else 64-2*lane)+run-1)<<10)+(src<<5)+dest
          rows.append((f'{op} {prefix}{dest}, {prefix}{src}, #{hex(mask)}',word))
          if dest==0:
            name=f'p{bits}_{lane}_{run}_{opcode}'
            proofs += [f'pub {name} : A64.decode_logical_immediate {word} ≡ some (A64.write {wide} {dest} λ x. {fn} (x {src}) {mask})\n{name} = refl\n']
  for rightward in (False,True):
    for count in range(1,bits):
      for dest,left,right in ((0,1,2),(7,3,4),(15,14,13)):
        word=(1<<31 if bits==64 else 0)+0x2a000000+((1<<22) if rightward else 0)+(right<<16)+(count<<10)+(left<<5)+dest
        rows.append((f'orr {prefix}{dest}, {prefix}{left}, {prefix}{right}, {"lsr" if rightward else "lsl"} #{count}',word))
(here/'src/Generated.antt').write_text(''.join(proofs))
with tempfile.TemporaryDirectory() as tmp:
  s=Path(tmp)/'p.s';o=Path(tmp)/'p.o'
  s.write_text('.text\n'+'\n'.join(line for line,_ in rows)+'\n')
  subprocess.run(['xcrun','clang','-c',str(s),'-o',str(o)],check=True)
  actual=[int(x,16) for x in re.findall(r'^\s*[0-9a-f]+:\s+([0-9a-f]{8})\s',subprocess.check_output(['xcrun','llvm-objdump','-d',str(o)],text=True),re.M)]
  assert actual==[word for _,word in rows],(len(actual),len(rows))
  print(f'{len(rows)} exact assembler encoding comparisons passed; 531 concrete logical decoder equations generated')
