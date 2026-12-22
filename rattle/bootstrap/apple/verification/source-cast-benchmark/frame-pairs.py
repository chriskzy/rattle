#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Count potential one-instruction FP-relative load/store folds in a static loop."""
import argparse
import collections
import re

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("disassembly", help="otool -tvV output")
parser.add_argument("start", type=lambda x: int(x, 0))
parser.add_argument("end", type=lambda x: int(x, 0))
args = parser.parse_args()
rows = []
with open(args.disassembly) as file:
    for line in file:
        match = re.match(r"([0-9a-f]{16})\s+(\S+)\s*(.*)", line)
        if match and args.start <= int(match[1], 16) <= args.end:
            rows.append((int(match[1], 16), match[2], match[3]))
assert rows, "empty loop bounds"
all_pairs, small = collections.Counter(), collections.Counter()
depths = []
for (_, op, operands), (_, next_op, next_operands) in zip(rows, rows[1:]):
    if op != "sub":
        continue
    match = re.fullmatch(r"(x\d+), x29, #(0x[0-9a-f]+|\d+)", operands)
    if not match:
        continue
    register, depth = match[1], int(match[2], 0)
    if next_op.startswith(("ldr", "str", "ldp", "stp")) and re.search(
        r"\[" + register + r"(?:\]|, #0x0\])", next_operands
    ):
        all_pairs[next_op] += 1
        depths.append(depth)
        if depth <= 256:
            small[next_op] += 1
print("static instructions:", len(rows))
print("candidate adjacent FP SUB + memory pairs:", sum(all_pairs.values()), dict(all_pairs))
print("negative signed imm9 candidates:", sum(small.values()), dict(small))
print("depth range:", (min(depths), max(depths)) if depths else None)
print("Candidate count only; scratch liveness and exact placement/rights must still be verified.")
