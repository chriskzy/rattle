# SPDX-License-Identifier: Apache-2.0
"""Exact integer sqrt oracle: compare squared midpoint, no host float."""
import math,random,struct,sys
from pathlib import Path

def oracle(width,b):
    fb,eb=(23,8) if width==32 else (52,11)
    h=1<<fb; qbit=h>>1; emax=(1<<eb)-1; bias=emax>>1
    sign=1<<(width-1); e=(b>>fb)&emax; m=b&(h-1); inf=emax<<fb
    if e==emax:
        if m:return b|qbit,0 if m&qbit else 1
        if b&sign:return inf|qbit,1
        return b,0
    if not e and not m:return b,0
    if b&sign:return inf|qbit,1
    units=(h+m)<<(e-1) if e else m
    # Root expressed in minsub units: sqrt(units * 2^(bias+fb-1)).
    n=units<<(bias+fb-1)
    floor=math.isqrt(n); drop=max(floor.bit_length()-(fb+1),0)
    q=floor>>drop
    lost=n!=(q<<drop)**2
    midpoint=(2*q+1)<<drop
    if 4*n>midpoint**2 or (4*n==midpoint**2 and q&1):q+=1
    if q==2*h:q>>=1;drop+=1
    assert q>=h and drop+1<emax
    return ((drop+1)<<fb)|(q-h),16 if lost else 0

def cases():
    rng=random.Random(0x4d7231)
    for width in (32,64):
        fb,eb=(23,8) if width==32 else (52,11)
        h=1<<fb; emax=(1<<eb)-1;sg=1<<(width-1)
        for e in range(emax+1):
            for m in [0,1,h//2-1,h//2,h-1]:
                for sign in (0,sg):yield width,sign|(e<<fb)|m
        for i in range(65536):
            b=rng.getrandbits(width)
            yield width,b
            yield width,b&~sg
            yield width,b&~(emax<<fb)
if __name__=="__main__":
    out=Path(sys.argv[1]);n=0
    with out.open("wb") as f:
        for w,x in cases():
            y,flags=oracle(w,x);f.write(struct.pack("<QQQQ",w,x,y,flags));n+=1
    print(f"{n} independent sqrt cases")
