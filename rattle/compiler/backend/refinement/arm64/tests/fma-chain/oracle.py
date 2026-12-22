# SPDX-License-Identifier: Apache-2.0
import sys,random,struct,importlib.util
from pathlib import Path
p=Path(__file__).resolve().parent.parent/"fp-fused/oracle.py"
spec=importlib.util.spec_from_file_location("fused_oracle",p);m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
def cases():
    rng=random.Random(0x8316e1)
    for w,fb,emax in [(32,23,255),(64,52,2047)]:
        h=1<<fb;sg=1<<(w-1);inf=emax<<fb;one=(emax//2)<<fb
        edges=[0,sg,1,sg|1,h-1,h,sg|h,one-2,one,one+1,sg|one,one+h,one-h,inf-1,sg|(inf-1),inf,sg|inf,inf|1,sg|inf|9,inf|h//2|31,sg|inf|h//2|17]
        for a in edges:
            for b in edges:
                for c in edges:
                    d=edges[rng.randrange(len(edges))];e=edges[rng.randrange(len(edges))]
                    yield w,a,b,c,d,e
        for i in range(32768):
            a,b,c,d,e=[rng.getrandbits(w) for _ in range(5)]
            if i%4==1:c=a^sg;b=one
            if i%4==2:d=a;e=b
            if i%4==3:c=edges[rng.randrange(len(edges))]
            yield w,a,b,c,d,e
if __name__=="__main__":
    count=0
    with Path(sys.argv[1]).open("wb") as f:
        for w,a,b,c,d,e in cases():
            x,flags1=m.oracle(w,a,b,c);y,flags2=m.oracle(w,d,e,x)
            f.write(struct.pack("<QQQQQQQQQ",w,a,b,c,d,e,x,y,flags1|flags2));count+=1
    print(f"{count} independent two-FMA chain cases")
