# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Count the smallest backward branch containing all four scalar casts."""
import collections
import json
from pathlib import Path
import re
import sys


def counts(path):
    instructions = []
    for line in Path(path).read_text().splitlines():
        match = re.match(r"^([0-9a-f]+)\s+(\S+)\s*(.*)$", line)
        if match:
            instructions.append((int(match[1], 16), match[2], match[3]))
    casts = [address for address, op, args in instructions
             if op == "ucvtf" and "s0, w0" in args]
    assert len(casts) == 4, "unexpected cast fixture"
    loops = [(int(args, 16), address) for address, op, args in instructions
             if op == "b" and re.fullmatch(r"0x[0-9a-f]+", args)
             and int(args, 16) < min(casts) and address > max(casts)]
    start, end = min(loops, key=lambda bounds: bounds[1] - bounds[0])
    hot = [(op, args) for address, op, args in instructions if start <= address <= end]
    hist = collections.Counter(op for op, _ in hot)
    return {
        "start": hex(start), "end": hex(end), "instructions": len(hot),
        "memory_ops": sum(n for op, n in hist.items()
                          if op.startswith(("ldr", "str", "ldur", "stur", "ldp", "stp"))),
        "negative_unscaled": sum(n for op, n in hist.items() if op.startswith(("ldur", "stur"))),
        "fp_subtractions": sum(op == "sub" and bool(re.search(r"x29, #", args))
                               for op, args in hot),
        "casts": len(casts),
    }


if __name__ == "__main__":
    print(json.dumps({"baseline": counts(sys.argv[1]), "candidate": counts(sys.argv[2])}, indent=2))
