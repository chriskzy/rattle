#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Paired native 4MiB logical reads: fixed 256-byte scratch versus 64KiB batched arena, both Rattle and Rust."""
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
    parser.add_argument('--rattle', type=pathlib.Path, required=True)
    parser.add_argument('--rust', type=pathlib.Path, required=True)
    parser.add_argument('--rounds', type=int, default=25)
    parser.add_argument('--seed', type=int, default=20261222)
    parser.add_argument('--out', type=pathlib.Path, required=True)
    args = parser.parse_args()
    rattle = args.rattle.resolve(strict=True)
    rust = args.rust.resolve(strict=True)
    cases = {'rattle_scratch': ([rattle,'scratch'],37), 'rattle_arena': ([rattle,'arena'],37), 'rust_scratch': ([rust,'scratch'],0), 'rust_arena': ([rust,'arena'],0)}
    expected = sum((i*17+(i//256)*13+(i//65536)*71+3)%256 for rnd in range(64) for tile in range(256) for i in [((rnd*3+1)%4)*65536+tile*256+(tile*29+rnd*11+7)%256])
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
    wins = {metric: {name: sum(r['values']['rattle_arena'][metric] < r['values'][name][metric] for r in rows) for name in ['rattle_scratch','rust_arena','rust_scratch']} for metric in ['cpu_ns','wall_ns']}
    result = {'logical_bytes_per_variant': 4194304, 'logical_tiles_per_variant': 16384, 'scratch_calls': 16384, 'arena_calls': 64, 'scratch_block_bytes': 256, 'arena_block_bytes': 65536, 'seed': args.seed, 'warmup_rounds': 4, 'rows': rows, 'medians': summary, 'rattle_arena_wins': wins}
    args.out.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps({'medians': summary, 'rattle_arena_wins': wins}, indent=2))


if __name__ == '__main__':
    main()
