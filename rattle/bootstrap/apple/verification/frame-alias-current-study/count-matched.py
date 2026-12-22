import json,re,sys,pathlib,hashlib
p=pathlib.Path(sys.argv[1]); result={}
for mode in ('raw','identity','cast','scalar','scalar8','fma'):
 result[mode]={}
 for v in ('baseline','candidate'):
  f=p/f'{v}-{mode}-build'/'disassembly'
  code=[]
  for l in f.read_text().splitlines():
   m=re.match(r'^([0-9a-f]+)\s+(\S+)\s*(.*)$',l)
   if m:code.append((int(m[1],16),m[2],m[3]))
  loops=[(int(s,16),a) for a,o,s in code if o=='b' and re.fullmatch('0x[0-9a-f]+',s) and int(s,16)<a]
  a,b=max(loops,key=lambda z:z[1]-z[0])
  hot=[(o,s) for addr,o,s in code if a<=addr<=b]
  assert len(hot)>100
  result[mode][v]={
   'start':hex(a),'end':hex(b),'instructions':len(hot),
   'memory_ops':sum(o.startswith(('ldr','str','ldp','stp','ldur','stur')) for o,s in hot),
   'fp_subtractions':sum(o=='sub' and 'x29, #' in s for o,s in hot),
   'sp_memory_ops':sum(o.startswith(('ldr','str','ldp','stp','ldur','stur')) and '[sp,' in s for o,s in hot),
   'artifact_sha256':hashlib.sha256((p/f'{v}-{mode}').read_bytes()).hexdigest()}
print(json.dumps(result,indent=2))
