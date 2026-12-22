import json,resource,statistics,subprocess,time,sys,pathlib,random
root=pathlib.Path(sys.argv[1]);rng=random.Random(2638)
modes=['raw','identity','cast','scalar','scalar8','fma']
samples={mode:[] for mode in modes}
def run(name):
 before=resource.getrusage(resource.RUSAGE_CHILDREN);start=time.perf_counter_ns()
 status=subprocess.run([str(root/name)],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL).returncode
 wall=(time.perf_counter_ns()-start)/1e6;after=resource.getrusage(resource.RUSAGE_CHILDREN)
 cpu=1e3*((after.ru_utime-before.ru_utime)+(after.ru_stime-before.ru_stime))
 assert status==37,(name,status)
 return {'wall':wall,'cpu':cpu}
for mode in modes:
 for version in ['baseline','candidate']:run(version+'-'+mode)
for r in range(30):
 order=modes.copy();rng.shuffle(order)
 for mode in order:
  pair=['baseline','candidate'];rng.shuffle(pair)
  samples[mode].append({version:run(version+'-'+mode) for version in pair})
print(json.dumps(samples,indent=2))
