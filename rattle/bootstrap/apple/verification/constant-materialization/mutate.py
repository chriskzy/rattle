# SPDX-License-Identifier: Apache-2.0
"""Change the immediate of a shifted MOVZ in the fixtures, not the object layout."""
from pathlib import Path
import struct
import subprocess
import sys

source, dest = (Path(p) for p in sys.argv[1:])
data = bytearray(source.read_bytes())
lines = subprocess.check_output(["otool", "-l", source], text=True).splitlines()
section = next(i for i, x in enumerate(lines) if x.strip() == "sectname __text")
assert lines[section + 1].strip() == "segname __TEXT"
size = int(lines[section + 3].split()[1], 16)
start = int(lines[section + 4].split()[1])
for offset in range(start, start + size, 4):
    (word,) = struct.unpack_from("<I", data, offset)
    if (word & 0x7F800000) == 0x52800000 and (word & 0x00600000):
        struct.pack_into("<I", data, offset, word ^ (1 << 5))
        dest.write_bytes(data)
        break
else:
    raise SystemExit("no shifted MOVZ in __text")
