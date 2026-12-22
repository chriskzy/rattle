import json,statistics,sys,random
r=random.Random(22917)
data=json.load(open(sys.argv[1]));result={}
for mode,pairs in data.items():
 result[mode]={}
 for field in ('cpu','wall'):
  rel=[100*(p['candidate'][field]/p['baseline'][field]-1) for p in pairs]
  bs=sorted(statistics.median(r.choices(rel,k=len(rel))) for _ in range(10000))
  result[mode][field]={'baseline_median':statistics.median(p['baseline'][field] for p in pairs),
  'candidate_median':statistics.median(p['candidate'][field] for p in pairs),'paired_percent':statistics.median(rel),'95ci':[bs[250],bs[9750]],'wins':sum(x<0 for x in rel)}
print(json.dumps(result,indent=2))
