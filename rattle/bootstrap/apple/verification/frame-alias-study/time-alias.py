import json,resource,statistics,subprocess,time,sys,pathlib,random
old,new=map(pathlib.Path,sys.argv[1:3])
names={'baseline':old/'scalar-baseline','sp-only':old/'scalar-sp-only','loadcopy':new/'scalar-alias','previous':new/'scalar-storage','rust':old/'rust-baseline','rust-neon':old/'rust-neon-baseline'}
def run(path):
    before=resource.getrusage(resource.RUSAGE_CHILDREN)
    start=time.perf_counter_ns()
    status=subprocess.run([str(path)],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL).returncode
    wall=(time.perf_counter_ns()-start)/1e6
    after=resource.getrusage(resource.RUSAGE_CHILDREN)
    cpu=1e3*((after.ru_utime-before.ru_utime)+(after.ru_stime-before.ru_stime))
    assert status==37,(path,status)
    return {'wall':wall,'cpu':cpu}
for path in names.values(): run(path)
rng=random.Random(202617)
samples=[]
for r in range(20):
    order=list(names)
    rng.shuffle(order)
    samples.append({n:run(names[n]) for n in order})
summary={n:{k:statistics.median(row[n][k] for row in samples) for k in ('cpu','wall')} for n in names}
paired={}
for n in ('baseline','sp-only','previous'):
    paired[n]={}
    for k in ('cpu','wall'):
        changes=[100*(r['loadcopy'][k]/r[n][k]-1) for r in samples]
        boot=sorted(statistics.median(rng.choices(changes,k=len(changes))) for _ in range(10000))
        paired[n][k]={'median_percent':statistics.median(changes),'95_ci':[boot[250],boot[9750]],'wins':sum(v<0 for v in changes)}
print(json.dumps({'summary':summary,'paired':paired,'samples':samples},indent=2))
