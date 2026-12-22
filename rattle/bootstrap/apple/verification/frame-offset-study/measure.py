# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import pathlib,sys,subprocess,time,statistics,json,random
p=pathlib.Path(sys.argv[1]); names=('raw','identity','cast'); modes=('original','patched','compact')
paths={n+'/'+mode:p/(n+'-'+mode) for n in names for mode in modes}
samples={k:[] for k in paths}; rng=random.Random(73)
for _ in range(18):
    order=list(paths);rng.shuffle(order)
    for k in order:
        t=time.perf_counter_ns();r=subprocess.run([paths[k]],capture_output=True);elapsed=(time.perf_counter_ns()-t)/1e6
        assert r.returncode==37,(k,r.returncode);samples[k].append(elapsed)
res={k:{'median':statistics.median(v[3:]),'range':[min(v[3:]),max(v[3:])],'samples':v[3:]} for k,v in samples.items()}
(p/'compact-timing.json').write_text(json.dumps(res,indent=2)+'\n')
for n in names:
    a,b,z=[res[n+'/'+m]['median'] for m in modes];print(n,a,b,z,'reduction %',100*(a-z)/a)
