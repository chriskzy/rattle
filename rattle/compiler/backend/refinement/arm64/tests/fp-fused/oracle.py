# SPDX-License-Identifier: Apache-2.0
"""Integer exact fused multiply-add oracle, independent of host float."""
import random,struct,sys
from pathlib import Path

def oracle(width,a,b,c):
    fb,eb=(23,8) if width==32 else (52,11)
    h=1<<fb; qbit=h>>1; emax=(1<<eb)-1; bias=emax>>1
    sign=1<<(width-1); inf=emax<<fb; one=1<<(bias+fb-1)
    def split(v):
        s=bool(v&sign);e=(v>>fb)&emax;m=v&(h-1)
        if e==emax:return s,("nan" if m else "inf"),m
        return s,"finite",(h+m)<<(e-1) if e else m
    x,y,z=split(a),split(b),split(c)
    for raw,v in ((c,z),(a,x),(b,y)):
        if v[1]=="nan" and not v[2]&qbit:return raw|qbit,1
    sx,kx,mx=x;sy,ky,my=y;sz,kz,mz=z
    if (kx=="inf" and ky=="finite" and my==0) or (ky=="inf" and kx=="finite" and mx==0):
        return inf|qbit,1
    for raw,v in ((c,z),(a,x),(b,y)):
        if v[1]=="nan":return raw|qbit,0
    sp=sx!=sy
    if kx=="inf" or ky=="inf":
        if kz=="inf" and sp!=sz:return inf|qbit,1
        return inf|(sign if sp else 0),0
    if kz=="inf":return c,0
    raw=(-mx*my if sp else mx*my)+(-mz*one if sz else mz*one)
    sw=sign if raw<0 or (raw==0 and sp and sz) else 0
    mag=abs(raw)
    if not mag:return sw,0
    shift=max((mag//one).bit_length()-(fb+1),0)
    q,r=divmod(mag,one<<shift);step=one<<shift
    lost=bool(r)
    if 2*r>step or (2*r==step and q&1):q+=1
    if q==2*h:q>>=1;shift+=1
    if q<h:assert shift==0;out=q
    else:
        exp=shift+1
        if exp>=emax:return sw|inf,20
        out=(exp<<fb)|(q-h)
    return sw|out,(24 if mag<h*one else 16) if lost else 0

def cases():
    rng=random.Random(0x6b19a1)
    for width in (32,64):
        fb,eb=(23,8) if width==32 else (52,11);h=1<<fb;emax=(1<<eb)-1;sg=1<<(width-1);inf=emax<<fb;q=h//2;one=(emax//2)<<fb
        edges=[0,sg,1,sg|1,h-1,h,sg|h,one-1,one,one+1,sg|one,one+h,one-h,inf-1,sg|(inf-1),inf,sg|inf,inf|1,sg|inf|7,inf|q|11,sg|inf|q|31]
        for a in edges:
            for b in edges:
                for c in edges:yield width,a,b,c
        for i in range(32768):
            a,b,c=[rng.getrandbits(width) for _ in range(3)]
            if i%4==1:c=(a&~(h-1))^(sg);b=one
            if i%4==2:a&=(sg|h-1)
            if i%4==3:c=edges[rng.randrange(len(edges))]
            yield width,a,b,c
if __name__=="__main__":
    out=Path(sys.argv[1]);n=0
    with out.open("wb") as f:
        for w,a,b,c in cases():
            z,flags=oracle(w,a,b,c);f.write(struct.pack("<QQQQQQ",w,a,b,c,z,flags));n+=1
    print(f"{n} independent fused cases")
