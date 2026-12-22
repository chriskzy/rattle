#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Paired randomized exact tile GOT-site experiment with optimized Rust control."""
import argparse
import json
import pathlib
import random
import statistics
import struct
import subprocess
import tempfile


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--baseline', type=pathlib.Path, required=True)
    parser.add_argument('--candidate', type=pathlib.Path, required=True)
    parser.add_argument('--rust', type=pathlib.Path, required=True)
    parser.add_argument('--rounds', type=int, default=50)
    parser.add_argument('--seed', type=int, default=20261222)
    parser.add_argument('--out', type=pathlib.Path, required=True)
    args = parser.parse_args()
    baseline = args.baseline.resolve(strict=True)
    candidate = args.candidate.resolve(strict=True)
    rust = args.rust.resolve(strict=True)
    cases = {'classic': ([baseline], 37), 'relative': ([candidate], 37), 'rust': ([rust], 0)}
    expected = 16384 * 255 // 2
    rng = random.Random(args.seed)
    rows = []
    for rnd in range(-4, args.rounds):
        order = list(cases)
        rng.shuffle(order)
        values = {}
        for name in order:
            cmd, expected_exit = cases[name]
            with tempfile.TemporaryDirectory(prefix='rattled-scratch-bench.') as scratch_dir:
                proc = subprocess.run(cmd, cwd=scratch_dir, capture_output=True, timeout=45)
                assert proc.returncode == expected_exit, (name, proc.returncode, proc.stdout.hex(), proc.stderr)
                assert len(proc.stdout) == 24, (name, proc.stdout.hex(), proc.stderr)
                cpu, wall, checksum = struct.unpack('<3Q', proc.stdout)
                assert checksum == expected and cpu > 0 and wall > 0, (cpu, wall, checksum)
                assert not list(pathlib.Path(scratch_dir).iterdir()), (name, scratch_dir)
            values[name] = {'cpu_ns': cpu, 'wall_ns': wall, 'checksum': checksum}
        if rnd >= 0:
            rows.append({'round': rnd, 'order': order, 'values': values})
    summary = {metric: {name: statistics.median(r['values'][name][metric] for r in rows) for name in cases} for metric in ['cpu_ns', 'wall_ns']}
    wins = {metric: {name: sum(r['values']['relative'][metric] < r['values'][name][metric] for r in rows) for name in ['classic','rust']} for metric in ['cpu_ns','wall_ns']}
    result = {'operations_per_variant': 16384, 'bytes_per_read': 256, 'seed': args.seed, 'warmup_rounds': 4, 'rows': rows, 'medians': summary, 'relative_wins': wins}
    args.out.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps({'medians': summary, 'relative_wins': wins}, indent=2))


if __name__ == '__main__':
    main()
