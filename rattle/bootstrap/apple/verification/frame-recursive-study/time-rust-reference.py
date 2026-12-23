# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import os,subprocess,time,resource,random,statistics,json,pathlib,sys
D=pathlib.Path(sys.argv[1]); B=pathlib.Path(sys.argv[2]); rng=random.Random(2115000)
config={'raw':[str(B/'raw/program'),str(D/'raw')], 'identity':[str(B/'identity/program'),str(D/'identity')], 'cast':[str(B/'cast/program'),str(D/'cast_scalar'),str(D/'cast_neon')]}
res={}
for name,paths in config.items():
  vals=[[] for _ in paths]
  for path in paths:
    assert subprocess.run([path],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL).returncode==37
  for rep in range(25):
    order=list(range(len(paths)));rng.shuffle(order)
    for j in order:
      s=resource.getrusage(resource.RUSAGE_CHILDREN);t=time.perf_counter_ns();r=subprocess.run([paths[j]],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL);dt=(time.perf_counter_ns()-t)/1e6;e=resource.getrusage(resource.RUSAGE_CHILDREN);assert r.returncode==37
      vals[j].append({'cpu_ms':1000*((e.ru_utime+e.ru_stime)-(s.ru_utime+s.ru_stime)),'wall_ms':dt})
  res[name]={ 'paths':paths, 'raw':vals, 'medians':[{k:statistics.median(x[k] for x in a) for k in ('cpu_ms','wall_ms')} for a in vals]}
print(json.dumps(res,indent=2))
