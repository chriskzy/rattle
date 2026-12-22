#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import argparse,json,pathlib,random,statistics,struct,subprocess,tempfile
def main():
 p=argparse.ArgumentParser()
 for name in ['prior','planned','rust','out']:p.add_argument('--'+name,type=pathlib.Path,required=True)
 p.add_argument('--rounds',type=int,default=25);p.add_argument('--seed',type=int,default=20261222);a=p.parse_args()
 cases={'prior_pair':([a.prior.resolve(),'vectored'],37),'planned_pair':([a.planned.resolve(),'planned'],37),'rust_pair':([a.rust.resolve(),'vectored'],0),'prior_separate':([a.prior.resolve(),'scratch'],37)}
 rows=[];rng=random.Random(a.seed)
 for r in range(-4,a.rounds):
  order=list(cases);rng.shuffle(order);values={}
  for name in order:
   cmd,rc=cases[name]
   with tempfile.TemporaryDirectory(prefix='rattled-plan.') as d:
    q=subprocess.run(cmd,cwd=d,capture_output=True,timeout=60);assert q.returncode==rc,(name,q.returncode,q.stdout,q.stderr)
    assert len(q.stdout)==24;c,w,s=struct.unpack('<3Q',q.stdout);assert c>0 and w>0 and s==4177920;assert not list(pathlib.Path(d).iterdir())
    values[name]={'cpu_ns':c,'wall_ns':w,'checksum':s}
  if r>=0:rows.append({'round':r,'order':order,'values':values})
 medians={m:{n:statistics.median(r['values'][n][m] for r in rows) for n in cases} for m in ['cpu_ns','wall_ns']}
 wins={m:{n:sum(r['values']['planned_pair'][m]<r['values'][n][m] for r in rows) for n in cases if n!='planned_pair'} for m in medians}
 result={'rows':rows,'medians':medians,'planned_wins':wins,'seed':a.seed,'warmup':4,'logical_bytes':4194304,'logical_pairs':16384}
 a.out.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps({'medians':medians,'planned_wins':wins},indent=2))
if __name__=='__main__':main()
