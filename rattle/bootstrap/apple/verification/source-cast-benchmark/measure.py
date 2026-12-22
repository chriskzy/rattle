# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Validate an independent checksum, then rotate warm process timings."""
from pathlib import Path
import json
import statistics
import struct
import subprocess
import sys
import time

path = Path(sys.argv[1])
modes = sys.argv[2:]
state = 0x98765432
mask = 2**32 - 1
acc = 0
for _ in range(1_000_000):
    for offset in (0, 0x12345678, 0x87654321, 0x5fe3d2c1):
        bits, = struct.unpack("<I", struct.pack("<f", (state + offset) & mask))
        acc = (acc + bits) & mask
    state = (state + 0x9e3779b9) & mask
assert acc == 0xb95b154f, hex(acc)

def run(mode):
    start = time.perf_counter_ns()
    result = subprocess.run([str(path / mode)], check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    elapsed = (time.perf_counter_ns() - start) / 1e6
    if result.returncode != 37:
        raise RuntimeError(f"{mode} returned {result.returncode}; checksum failed")
    return elapsed

for mode in modes:
    run(mode)
samples = {mode: [] for mode in modes}
for index in range(15):
    k = index % len(modes)
    for mode in modes[k:] + modes[:k]:
        samples[mode].append(run(mode))
results = {
    mode: {
        "median_ms": statistics.median(values),
        "min_ms": min(values),
        "max_ms": max(values),
        "ns_per_lane_including_launch": statistics.median(values) / 4,
        "samples_ms": values,
    } for mode, values in samples.items()
}
print(json.dumps(results, indent=2))
