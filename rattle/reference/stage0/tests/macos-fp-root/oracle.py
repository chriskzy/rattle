# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import importlib.util
from pathlib import Path
p=Path(__file__).resolve().parents[4]/"compiler/backend/refinement/arm64/tests/fp-root/oracle.py"
spec=importlib.util.spec_from_file_location("oracle",p)
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
state=0x32715467b9ac0d31;acc=[0,0]
for _ in range(131072):
    for j,(w,mask) in enumerate(((32,0x7f7fffff),(64,0x7fefffffffffffff))):
        z,_=m.oracle(w,state&mask);acc[j]=(acc[j]+z)&((1<<w)-1)
    state=(state+0x9e3779b97f4a7c15)&0xffffffffffffffff
assert acc==[526551472, 4377339134556575124],acc
print("Independent integer-oracle checksums verified.")
