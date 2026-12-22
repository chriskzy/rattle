# SPDX-License-Identifier: Apache-2.0
"""Independent exact default-FPCR oracle, expressed in min-subnormal units.
No host floating arithmetic; uses integer quotient/remainder and IEEE fields.
"""
import random, struct, sys
from pathlib import Path

def oracle(op, width, a, b):
    fb=23 if width==32 else 52
    eb=8 if width==32 else 11
    bias=(1<<(eb-1))-1
    expmax=(1<<eb)-1
    hidden=1<<fb
    signbit=1<<(width-1)
    quiet=1<<(fb-1)
    expmask=expmax<<fb
    payload=hidden-1
    def split(v):
        s=bool(v&signbit); e=(v>>fb)&expmax; frac=v&payload
        if e==expmax:
            return (s,"nan" if frac else "inf",frac)
        return (s,"finite",(hidden+frac)<<(e-1) if e else frac)
    x,y=split(a),split(b)
    # ARM: first sNaN before first qNaN; subtraction does not change its sign.
    for signalling in (True,False):
        for raw,t in ((a,x),(b,y)):
            if t[1]=="nan" and signalling==not_bool(t[2]&quiet):
                return raw|quiet,1 if signalling else 0
    sx,kx,mx=x; sy,ky,my=y
    if op==1: sy=not sy
    if op==2:
        if kx=="inf" or ky=="inf":
            if (kx=="finite" and mx==0) or (ky=="finite" and my==0): return expmask|quiet,1
            return (signbit if sx!=sy else 0)|expmask,0
        sign=sx!=sy; mag=mx*my; den=1<<(bias+fb-1)
    elif op==3:
        sign=sx!=sy; sw=signbit if sign else 0
        if kx=="inf":return (expmask|quiet,1) if ky=="inf" else (sw|expmask,0)
        if ky=="inf":return sw,0
        if my==0:return (expmask|quiet,1) if mx==0 else (sw|expmask,2)
        mag=mx << (bias+fb-1);den=my
    else:
        if kx=="inf" and ky=="inf":
            if sx!=sy: return expmask|quiet,1
            return (signbit if sx else 0)|expmask,0
        if kx=="inf": return (signbit if sx else 0)|expmask,0
        if ky=="inf": return (signbit if sy else 0)|expmask,0
        total=(-mx if sx else mx)+(-my if sy else my)
        mag=abs(total); den=1
        sign=(total<0) or (total==0 and sx and sy)
    signword=signbit if sign else 0
    if mag==0:return signword,0
    shift=max((mag//den).bit_length()-(fb+1),0)
    q,rem=divmod(mag,den<<shift)
    lost=rem!=0
    step=den<<shift
    if 2*rem>step or (2*rem==step and q&1):q+=1
    if q==2*hidden:q>>=1;shift+=1
    if q<hidden:
        assert shift==0
        word=q
    else:
        exp=shift+1
        if exp>=expmax:return signword|expmask,20
        word=(exp<<fb)|(q-hidden)
    tiny=mag<hidden*den
    return signword|word,(24 if tiny else 16) if lost else 0

def not_bool(x):
    return not bool(x)

def cases(seed=0xA612F3C8):
    rng=random.Random(seed)
    for width in (32,64):
        fb=23 if width==32 else 52; eb=8 if width==32 else 11
        sign=1<<(width-1); hidden=1<<fb; expmax=(1<<eb)-1
        expmask=expmax<<fb; q=1<<(fb-1)
        one=((expmax//2)<<fb)
        edges=[0,sign,1,sign|1,hidden-1,sign|(hidden-1),hidden,sign|hidden,
               one-1,one,one+1,sign|one,one-hidden,expmask-1,sign|(expmask-1),
               expmask,sign|expmask,expmask|1,sign|expmask|1,
               expmask|q,sign|expmask|q,expmask|q|31,sign|expmask|q|19]
        for op in range(4):
            # Exhaustive edge cross over 23 values plus broad and correlated random.
            for a in edges:
                for b in edges:yield width,op,a,b
            for i in range(8192):
                a=rng.getrandbits(width); b=rng.getrandbits(width)
                if i%4==1: b=(a&expmask)|(b&(sign|hidden-1))
                if i%4==2: a &= sign|(hidden-1)
                if i%4==3: b=edges[rng.randrange(len(edges))]
                yield width,op,a,b

def main():
    out=Path(sys.argv[1])
    with out.open("wb") as f:
        n=0
        for width,op,a,b in cases():
            want,flags=oracle(op,width,a,b)
            f.write(struct.pack("<QQQQQQ",width,op,a,b,want,flags));n+=1
    print(f"Generated {n} independent exact-oracle binary FP cases")
if __name__=="__main__":
    main()
