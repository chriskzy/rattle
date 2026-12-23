# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Compare added machine encodings against the Apple native assembler."""
import itertools
import re
import subprocess
import tempfile
asm, words = [], []
regs = (0,1,7,15,16,30)
for width in (32,64):
    r = "w" if width==32 else "x"
    for d,s,k in itertools.product(regs,regs,range(width)):
        asm.append(f"ror {r}{d}, {r}{s}, #{k}")
        words.append((0x13800000 if width==32 else 0x93c00000)+s*65536+k*1024+s*32+d)
for d,l,r,k in itertools.product(regs,regs,regs,range(1,32)):
    asm.append(f"add w{d}, w{l}, w{r}, lsl #{k}")
    words.append(0x0b000000+r*65536+k*1024+l*32+d)
for d,s,k in itertools.product(regs,regs,range(32)):
    for width in range(1,33-k):
        asm.append(f"ubfx w{d}, w{s}, #{k}, #{width}")
        words.append(0x53000000+k*65536+(k+width-1)*1024+s*32+d)
with tempfile.TemporaryDirectory(prefix="apple-rotates-") as directory:
    obj=directory+"/test.o"
    subprocess.run(["xcrun","clang","-target","arm64-apple-macos","-x","assembler","-c","-o",obj,"-"],input="\n".join(asm)+"\n",text=True,capture_output=True,check=True)
    out=subprocess.run(["xcrun","llvm-objdump","--disassemble",obj],text=True,capture_output=True,check=True).stdout
actual=[int(w,16)for w in re.findall(r"^\s*[0-9a-f]+:\s+([0-9a-f]{8})\s",out,flags=re.M)]
assert actual==words,(len(actual),len(words))
print(f"{len(words)} native assembler encodings matched")
