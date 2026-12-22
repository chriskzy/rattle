# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import importlib.util
from pathlib import Path
p=Path(__file__).resolve().parents[4]/"compiler/backend/refinement/arm64/tests/double-narrow/oracle.py"
spec=importlib.util.spec_from_file_location("oracle",p)
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
state=0x32715467b9ac0d31;acc=[0,0]
for _ in range(131072):
    x=state if state&0x7ff0000000000000!=0x7ff0000000000000 else state^0x0010000000000000
    y=state&0x800fffffffffffff | (((state&255)+896)<<52)
    for j,v in enumerate((x,y)):acc[j]=(acc[j]+m.oracle(v)[0])&0xffffffff
    state=(state+0x9e3779b97f4a7c15)&0xffffffffffffffff
assert acc==[1410593487, 3243799303],acc
print("Independent integer-oracle checksums verified.")
