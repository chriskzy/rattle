# SPDX-License-Identifier: Apache-2.0
"""FP64→FP32 exact integer field oracle with ARM tininess before rounding."""
import random, struct, sys
from pathlib import Path

def oracle(b):
    sign=(b>>63)<<31
    e=(b>>52)&2047; frac=b&((1<<52)-1)
    if e==2047:
        return (sign|0x7f800000,0) if not frac else (sign|0x7fc00000|(frac>>29),0 if frac&(1<<51) else 1)
    # magnitude in units of smallest binary32 subnormal, represented as fraction
    m=(1<<52)|frac if e else frac
    shift=(e if e else 1)-1023-52+149
    num=m<<max(shift,0);den=1<<max(-shift,0)
    if not num:return sign,0
    drop=max((num//den).bit_length()-24,0)
    q,r=divmod(num,den<<drop)
    step=den<<drop
    if 2*r>step or (2*r==step and q&1):q+=1
    if q==1<<24:q>>=1;drop+=1
    if q<1<<23:
        assert drop==0
        out=q
    else:
        exp=drop+1
        if exp>=255:return sign|0x7f800000,20
        out=(exp<<23)|(q-(1<<23))
    return sign|out, (24 if num<(1<<23)*den else 16) if r else 0

def cases():
    rng=random.Random(0x6821804)
    # Each boundary and its nearest representable F64 neighbours.
    for e in (0,1,873,874,875,896,897,898,1022,1023,1024,1149,1150,1151,2046,2047):
        for frac in (0,1,(1<<29)-1,1<<29,(1<<29)+1,(1<<51)-1,1<<51,(1<<51)+1,(1<<52)-1):
            for s in (0,1):yield (s<<63)|(e<<52)|frac
    for exponent in range(1,255):
        # all target exponent transitions, lower/upper half ties and adjacent bit patterns
        q=exponent+896
        for center in (q<<52,(q<<52)+(1<<28),((q<<52)+(1<<52))-(1<<28)):
            for n in (-1,0,1):
                for s in (0,1):yield (s<<63)|(center+n)
    # Half of min-subnormal, min-normal boundary tininess, overflow threshold.
    for center in (873<<52,874<<52,897<<52,(897<<52)-(1<<28), (1151<<52)-(1<<28)):
        for delta in range(-4,5):
            for s in (0,1):yield (s<<63)|(center+delta)
    for i in range(262144):
        b=rng.getrandbits(64)
        yield b
        yield (b&(0x800fffffffffffff))|((873+rng.randrange(279))<<52)
        yield (b&0x800fffffffffffff)|0x7ff0000000000000

if __name__=="__main__":
    out=Path(sys.argv[1]); count=0
    with out.open("wb") as f:
        for raw in cases():
            bits,flags=oracle(raw); f.write(struct.pack("<QQQ",raw,bits,flags));count+=1
    print(f"{count} independent narrow cases")
