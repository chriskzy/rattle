# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import importlib.util
from pathlib import Path
root=Path(__file__).resolve().parents[4]
p=root/"compiler/backend/refinement/arm64/tests/fp-arithmetic/oracle.py"
spec=importlib.util.spec_from_file_location("integer_oracle",p)
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
x=0x32715467b9ac0d31; y=0x6642ce7df1930a85; acc=[0]*8
for _ in range(32768):
    for w,mask,j in [(32,0xff7fffff,0),(64,0xffefffffffffffff,4)]:
        a,b=x&mask,y&mask
        for op in range(4): acc[j+op]=(acc[j+op]+m.oracle(op,w,a,b)[0])&((1<<w)-1)
    x=(x+0x9e3779b97f4a7c15)&0xffffffffffffffff
    y=(y+0xd1b54a32d192ed03)&0xffffffffffffffff
assert acc==[0x4e3df64b,0x506daba7,0x3b962b34,0x2035945e,0x1408d652c366c651,0x15a48de93b76d2a5,0xd548272f10bac2f,0x303e58b1b672ecce],acc
print("Independent integer-oracle checksum sequence verified.")
