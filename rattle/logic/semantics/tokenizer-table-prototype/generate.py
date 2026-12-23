from pathlib import Path
import sys
import math
import json
N=int(sys.argv[1])
K=int(sys.argv[2])
if N <= 0 or K <= 0 or math.gcd(277, N) != 1:
    raise SystemExit("require positive rows/chunk and coprime(277, rows)")
dest=Path(__file__).parent/"src"
rows = [(i+4294967296*(i//256), (277*i+3)%N) for i in range(N)]
def lit(rs):
    return "[ "+",\n".join("  record { key = %d; rank = %d }" % (k,r) for k,r in rs)+" ]"
def summary(rs):
    return f"record {{ count = {len(rs)}; first = {rs[0][0]}; last = {rs[-1][0]}; mask = {hex(sum(1<<r for _,r in rs))} }}"
common='''from std.List use [], ◌∷◌
from std.Path use refl, ◌≡◌
from std.Bool use true, false
from BpeChunks.Model use Certificate, summarize, assembled, covers
'''
chunks=[rows[i:i+K] for i in range(0,N,K)]
chunked=common
for i,rs in enumerate(chunks):
    chunked+=f"abbrev c{i} : Certificate {N}\nc{i} = record {{\n rows = {lit(rs)};\n summary = {summary(rs)};\n checked = refl\n}}\n"
chunked+=f"pub valid : covers {N} (assembled {N} [ "+", ".join(f"c{i}" for i in range(len(chunks)))+" ]) ≡ true\nvalid = refl\n"
(dest/"Chunked.antt").write_text(chunked)
(dest/"Direct.antt").write_text(common+f"pub valid : covers {N} (summarize {N} {lit(rows)}) ≡ true\nvalid = refl\n")
(dest/"Pairwise.antt").write_text(common.replace("Certificate, summarize, assembled, covers","direct_pairwise")+f"pub valid : direct_pairwise {N} {lit(rows)} ≡ true\nvalid = refl\n")
(dest/"Lib.antt").write_text("mod Smoke\nmod Model\nmod Chunked\nmod Direct\nmod Pairwise\nmod Negatives\nmod Forged\n")
(dest.parent/"table.json").write_text(json.dumps(rows))
