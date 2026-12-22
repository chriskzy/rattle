# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Compare fixed encoding formulas against native Apple LLVM assembler."""
import itertools
import re
import subprocess
import tempfile

asm, words = [], []
for width in (32,64):
    r = "w" if width == 32 else "x"
    sf = 0 if width == 32 else 0x80000000
    for d, l, q, k in itertools.product((0,1,7,15,16,30), (0,1,15,30), (0,1,15,30), range(1,width)):
        asm += [f"add {r}{d}, {r}{l}, {r}{q}, lsr #{k}",
                f"sub {r}{d}, {r}{l}, {r}{q}, lsl #{k}"]
        words += [sf+0x0b400000+q*65536+k*1024+l*32+d,
                  sf+0x4b000000+q*65536+k*1024+l*32+d]
    for d,l,k in itertools.product((0,1,7,15,16,30),(0,1,15,30),range(1,width)):
        asm += [f"asr {r}{d}, {r}{l}, #{k}"]
        words += [(0x13000000 if width==32 else 0x93400000)+k*65536+(width-1)*1024+l*32+d]
with tempfile.TemporaryDirectory(prefix="signed-arm64-encoding-") as directory:
    obj = directory + "/test.o"
    subprocess.run(["xcrun","clang","-target","arm64-apple-macos","-x","assembler","-c","-o",obj,"-"], input="\n".join(asm)+"\n", text=True, capture_output=True, check=True)
    out = subprocess.run(["xcrun","llvm-objdump","--disassemble",obj], text=True, capture_output=True, check=True).stdout
actual = [int(w,16) for w in re.findall(r"^\s*[0-9a-f]+:\s+([0-9a-f]{8})\s", out, flags=re.M)]
assert actual == words, (len(actual),len(words))
print(f"{len(words)} native assembler encodings matched")
