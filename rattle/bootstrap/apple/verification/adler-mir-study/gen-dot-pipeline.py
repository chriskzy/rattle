# SPDX-License-Identifier: LicenseRef-MITNC-1.0
from pathlib import Path
import sys,itertools
d=Path(sys.argv[1]); base=(d/'dot32-proof.s').read_text();start=base.index('Lpair:\n')+len('Lpair:\n');end=base.index('sub w9,w9,#2',start)
def generate(pre:int, moveonly:bool, prior:str, dotorder:str):
    out=[]
    def e(*x):out.extend(x)
    old=[list(range(4)),list(range(4,8))];free=list(range(16,20))
    def mov(new,j):e(f'mov v{new[j]}.16b,v21.16b')
    def mla(new,prev,j):e(f'mla v{new[j]}.4s,v{prev[j]}.4s,v20.4s')
    def prioradd(k):e(f'add v{26+k}.4s,v{26+k}.4s,v{24+k}.4s')
    def uzp(new,prev):
        e(f'uzp2 v{prev[0]}.16b,v{new[0]}.16b,v{new[1]}.16b',f'uzp2 v{prev[1]}.16b,v{new[2]}.16b,v{new[3]}.16b',f'uzp2 v{prev[0]}.16b,v{prev[0]}.16b,v{prev[1]}.16b')
    def dots(k,buf):
        t=f'udot v{24+k}.4s,v{buf}.16b,v23.16b';w=f'udot v{28+k}.4s,v{buf}.16b,v{30+k}.16b'
        e(*( [t,w] if dotorder=='tw' else [w,t]))
    for orders in ([0,1],[1,0]):
        k0,k1=orders;old0=old[k0];new0=free;old1=old[k1];new1=old0
        if prior=='begin':prioradd(k0);prioradd(k1)
        for j in range(4):mov(new0,j)
        for j in range(4):mla(new0,old0,j)
        if prior=='after':prioradd(k0)
        uzp(new0,old0)
        if prior=='dot':prioradd(k0)
        # Precompute independent second-bank values in the old register slots
        # no longer needed by first-bank UZP, retaining old0[0] packed bytes.
        prejs=list(range(1,1+pre))
        for j in prejs:mov(new1,j)
        if not moveonly:
            for j in prejs:mla(new1,old1,j)
        dots(k0,old0[0])
        rest=[j for j in range(4) if j not in prejs]
        for j in rest:mov(new1,j)
        for j in (range(4) if moveonly else rest):mla(new1,old1,j)
        if prior=='after':prioradd(k1)
        uzp(new1,old1)
        if prior=='dot':prioradd(k1)
        dots(k1,old1[0])
        old[k0],old[k1],free=new0,new1,old1
    assert old==[list(range(4)),list(range(4,8))] and free==list(range(16,20))
    return base[:start]+'\n'.join(out)+'\n'+base[end:]
for pre,prior,mo in itertools.product((1,2,3),('begin','after','dot'),(False,True)):
    name=f'pi{pre}-{prior}-{int(mo)}';(d/f'dotpipe-{name}.s').write_text(generate(pre,mo,prior,'tw'))
