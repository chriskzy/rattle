# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import importlib.util
from pathlib import Path
p=Path(__file__).resolve().parents[4]/"compiler/backend/refinement/arm64/tests/fp-fused/oracle.py"
spec=importlib.util.spec_from_file_location("oracle",p)
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
a=0x32715467b9ac0d31;b=0x6642ce7df1930a85;c=0xfbcde723ab13882c;acc=[0,0]
for _ in range(131072):
    for j,(w,mask) in enumerate(((32,0xff7fffff),(64,0xffefffffffffffff))):
        z,_=m.oracle(w,a&mask,b&mask,c&mask);acc[j]=(acc[j]+z)&((1<<w)-1)
    a=(a+0x9e3779b97f4a7c15)&0xffffffffffffffff
    b=(b+0xd1b54a32d192ed03)&0xffffffffffffffff
    c=(c+0x94d049bb133111eb)&0xffffffffffffffff
assert acc==[1099344234, 1252589221597090034],acc
print("Independent integer-oracle checksums verified.")
