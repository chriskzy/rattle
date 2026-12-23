# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Raw timing medians plus illustrative independent/dependent break-even.
An additive mixture is a planning heuristic only, not a measured workload.
"""
import csv, statistics, sys
from pathlib import Path
p = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent
for cohort in ('v1', 'v2', 'composed'):
    data = {}
    for mode in ('latency', 'throughput'):
        filename = f'composed-{mode}.csv' if cohort == 'composed' else f'{mode}-{cohort}.csv'
        for op, rnd, arm, ns in csv.reader((p/filename).open()):
            data.setdefault((op, mode, int(arm)), []).append(int(ns)/1e6)
    print(cohort, 'median milliseconds; parent, candidate, rust; candidate / rust')
    for op in dict.fromkeys(key[0] for key in data):
        l = [statistics.median(data[op, 'latency', arm]) for arm in range(3)]
        t = [statistics.median(data[op, 'throughput', arm]) for arm in range(3)]
        delta_l, delta_t = l[0]-l[1], t[1]-t[0]
        break_even = f'{100*delta_t/(delta_l+delta_t):.1f}%' if delta_l > 0 and delta_t > 0 else 'n/a'
        print(op, 'L', *(f'{v:.3f}' for v in l), f'{l[1]/l[2]:.2f}x',
              'T', *(f'{v:.3f}' for v in t), f'{t[1]/t[2]:.2f}x', 'break-even', break_even)
