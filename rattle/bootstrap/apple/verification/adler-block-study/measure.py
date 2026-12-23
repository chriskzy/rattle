#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import pathlib, sys, subprocess, time, statistics, csv, random
rattle,rust=map(pathlib.Path,sys.argv[1:3]); n=12
rng=random.Random(int(sys.argv[3])) if len(sys.argv)>3 else None
variants=[(f'rattle-{i}',[rattle,str(i)]) for i in range(5)]+[(f'rust-{i}',[rust,str(i)]) for i in range(6)]
values={name:[] for name,_ in variants}
writer=csv.writer(sys.stdout, lineterminator="\n");writer.writerow(['round','variant','elapsed_ns'])
for r in range(n):
 order=variants[r%len(variants):]+variants[:r%len(variants)]
 if rng: rng.shuffle(order)
 for name,command in order:
    t=time.perf_counter_ns(); process=subprocess.run(command); ns=time.perf_counter_ns()-t
    if process.returncode!=37: raise RuntimeError((name,process.returncode))
    if r>=2:
      values[name].append(ns);writer.writerow([r,name,ns])
print({name:round(statistics.median(group)/1e6,4) for name,group in values.items()},file=sys.stderr)
