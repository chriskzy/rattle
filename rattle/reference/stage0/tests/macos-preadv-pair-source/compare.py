#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import argparse,json,pathlib,random,statistics,struct,subprocess,tempfile
def main():
    p=argparse.ArgumentParser();p.add_argument('--rattle',type=pathlib.Path,required=True);p.add_argument('--rust',type=pathlib.Path,required=True);p.add_argument('--rounds',type=int,default=25);p.add_argument('--seed',type=int,default=20261222);p.add_argument('--out',type=pathlib.Path,required=True);a=p.parse_args()
    cases={f'{lang}_{mode}':([prog.resolve(),mode],rc) for lang,prog,rc in [('rattle',a.rattle,37),('rust',a.rust,0)] for mode in ['scratch','vectored']}
    expected=sum((i*17+(i//256)*13+(i//65536)*71+3)%256 for r in range(16384) for i in [((r*31+17)%1024)*256+(r*17+3)%128,((r*31+17)%1024)*256+128+(r*17+3)%128])
    rows=[];rng=random.Random(a.seed)
    for r in range(-4,a.rounds):
        order=list(cases);rng.shuffle(order);values={}
        for name in order:
            cmd,rc=cases[name]
            with tempfile.TemporaryDirectory(prefix='rattled-pair.') as d:
                q=subprocess.run(cmd,cwd=d,capture_output=True,timeout=60)
                assert q.returncode==rc,(name,q.returncode,q.stdout.hex(),q.stderr)
                assert len(q.stdout)==24
                c,w,s=struct.unpack('<3Q',q.stdout);assert c>0 and w>0 and s==expected,(name,c,w,s,expected);assert not list(pathlib.Path(d).iterdir())
                values[name]={'cpu_ns':c,'wall_ns':w,'checksum':s}
        if r>=0: rows.append({'round':r,'order':order,'values':values})
    medians={m:{n:statistics.median(r['values'][n][m] for r in rows) for n in cases} for m in ['cpu_ns','wall_ns']}
    wins={m:{n:sum(r['values']['rattle_vectored'][m]<r['values'][n][m] for r in rows) for n in cases if n!='rattle_vectored'} for m in medians}
    result={'rows':rows,'medians':medians,'rattle_vectored_wins':wins,'seed':a.seed,'warmup':4,'logical_bytes':4194304,'logical_pairs':16384,'logical_reads_scratch':32768,'logical_reads_vectored':16384,'array_bytes_each':128}
    a.out.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps({'medians':medians,'rattle_vectored_wins':wins},indent=2))
if __name__=='__main__':main()
