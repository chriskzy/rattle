# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import json, pathlib, statistics, subprocess, sys, time
rattle,rust=(pathlib.Path(x).resolve() for x in sys.argv[1:3])
paths={"scalar":rattle,"rust":rust}
names=list(paths); times={name:[] for name in names}
for i in range(15):
    for name in names[i%2:]+names[:i%2]:
        start=time.perf_counter_ns()
        result=subprocess.run([paths[name]],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
        duration=time.perf_counter_ns()-start
        assert result.returncode==37,(name,result.returncode)
        times[name].append(duration/1e6)
print(json.dumps({"samples_ms":times,"median_ms":{k:statistics.median(v) for k,v in times.items()}},indent=2))
