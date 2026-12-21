import hashlib,json,os,statistics,subprocess,sys,time
from pathlib import Path
d,r=map(Path,sys.argv[1:]); results=[]
env={**os.environ,"PEG_NO_PROBE":"1","PEG_DEC_THREADS":"8","PEG_FRESH":"1","PEG_QUEUE":"1"}
for codec in ("h264","av1"):
 for clip in ("motion","texture"):
  rows={k:[] for k in ("base","fast")}; hashes={}
  src=r/f"fixture-{clip}.mp4"
  def run(k,path):
   t=time.perf_counter_ns()
   p=subprocess.run([d/f"{codec}.{k}",src,path],check=True,env=env,capture_output=True,text=True)
   wall=(time.perf_counter_ns()-t)/1e6
   stages=[json.loads(s) for s in p.stderr.splitlines() if s.startswith('{"frames"')]
   assert len(stages)==1 and stages[0]["frames"]==60,p.stderr[-900:]
   return {"wall_ms":wall,**stages[0]}
  for k in rows:
   out=d/f"{codec}.{clip}.{k}.bytes"; run(k,out); hashes[k]=hashlib.sha256(out.read_bytes()).hexdigest()
  assert len(set(hashes.values()))==1,hashes
  for i in range(7):
   for k in (list(rows) if i%2==0 else list(reversed(rows))): rows[k].append(run(k,"/dev/null"))
  med={k:{metric:statistics.median(x[metric] for x in vals) for metric in vals[0]} for k,vals in rows.items()}
  results.append({"codec":codec,"clip":clip,"input_sha":hashlib.sha256(src.read_bytes()).hexdigest(),"output_sha":hashes["base"],"medians":med,"samples":rows})
  (d/"transcode.json").write_text(json.dumps(results,indent=2)+"\n")
  print(codec,clip,med["base"],med["fast"],flush=True)
