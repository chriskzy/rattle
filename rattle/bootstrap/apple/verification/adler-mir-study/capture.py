#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Lower the real fixture, require exact captured function shape, prove binding.

The untrusted textual extraction is checked against the fresh complete typed
MIR returned by lower_exports. No compiler emission or Stage0 build here.
"""
from pathlib import Path
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile

here = Path(__file__).resolve().parent
apple = here.parent.parent
loop_project = here.parent / "loop-prefix-study"
machine = here.parent / "adler-residency-study"
checker = os.environ["ANTT"]
source = Path(sys.argv[1]).resolve() if len(sys.argv)>1 else here/"block.rt"
out = Path(tempfile.mkdtemp(prefix="adler-mir-study-"))
print(f"Receipts: {out}", flush=True)
config = json.loads((loop_project / "antt-project.json").read_text())
config["mounts"] = {k: str((loop_project / v).resolve()) for k,v in config["mounts"].items() if k != "LoopPrefixStudy"}
for k,v in json.loads((machine / "antt-project.json").read_text())["mounts"].items():
    config["mounts"].setdefault(k, str((machine / v).resolve()))
config["mounts"]["AdlerResidencyStudy"] = str(machine)
config["name"] = "AdlerMirStudy"
(out / "antt-project.json").write_text(json.dumps(config))
src = out / "src"; src.mkdir()
def bs(p):
    return "[ " + ", ".join(map(str,p.read_bytes())) + " ]"
(src/"Lib.antt").write_text("""from Prim.Native.Nat use ℕ
from RattleApple use lower_exports
from RattleApple.MachO use mac
from RattleReference.Encoding.BuiltIn use Definition
from RattleReference.Prelude use Outcome, accepted
from std.List use List, [], ◌∷◌
from std.Logic use ◌×◌
abbrev pub result : Outcome (List (List ℕ × ℕ) × List Definition)
result = lower_exports mac """+bs(apple/"core.rt")+" [( [], "+bs(source)+")]\n")
with (out/"lower.log").open("w") as log:
    raw = subprocess.check_output([checker,"nf","--no-cache","--whole",str(src/"Lib.antt"),"result"],text=True,stderr=log)
(out/"lowered.txt").write_text(raw)
match = re.fullmatch(r"accepted \(\((97 ∷ 100 ∷ 108 ∷ 101 ∷ 114 ∷ 95 ∷ 98 ∷ 108 ∷ 111 ∷ 99 ∷ 107 ∷ \[\]), (\d+)\) ∷ \[\], RattleReference.Encoding.BuiltIn.of_code (\d+) record (.*)\)\s*", raw,re.S)
assert match and match[2]==match[3],"Refused: export or source shape changed"
entry = match[2]; name = match[1]
raw = raw.removeprefix("accepted ").strip()
a = raw.index("record {generics"); depth=0
for i in range(a,len(raw)):
    if raw[i]=="{": depth+=1
    if raw[i]=="}":
        depth-=1
        if depth==0: break
function=raw[a:i+1]; tail=raw[i+1:]
assert tail.startswith(" ∷ ") and tail.endswith(")")
tail=tail[3:-1]
digest=hashlib.sha256(function.encode()).hexdigest()
assert digest=="40d2d56b3e8edd66718544a5ffac641efcbbde732d2ec0004fe0b04311c00ba8", f"Refused: exact MIR changed: {digest}"
body=function.split("; body = ",1)[1][:-1]
start=body.index("RattleLanguage.Syntax.loop (")+len("RattleLanguage.Syntax.loop (")
i=start; depth=1
while depth:
    depth+=(body[i]=="(")-(body[i]==")"); i+=1
loop=body[start:i-1]
assert function.count(loop)==1
function_template=function.replace(loop,"loop_body",1)
(src/"Captured.antt").write_text("""-- Generated actual frontend lowering, exact captured syntax.
use RattleApple as A
from RattleApple.MachO use mac
from RattleLanguage.Syntax use Function, Body
from RattleReference.Encoding.BuiltIn use Definition
from RattleDenotation.Program use Program
from RattleDenotation.Context use Context
from RattleDenotation.Denotation use context_of
from Prim.Native.Nat use ℕ
from std.List use List, [], ◌∷◌
from std.Option use some, none
from std.Path use refl, ◌≡◌
abbrev pub loop_body : Body
loop_body = """+loop+"""
abbrev pub function : Function
function = """+function_template+"""
abbrev pub entry : ℕ
entry = """+entry+"""
abbrev pub definitions : List Definition
definitions = """+tail+"""
abbrev pub program : Program
program = A.export_program_of mac (RattleReference.Encoding.BuiltIn.of_code entry function ∷ definitions)
abbrev pub context : Context
context = elim (context_of program.declarations function []) [ some c ↦ c | none ↦ record { declarations = program.declarations; environment = [] } ]
pub function_exact : program.functions entry ≡ some function
function_exact = refl
pub context_exact : context_of program.declarations function [] ≡ some context
context_exact = refl
""")
(src/"Match.antt").write_text("""use AdlerMirStudy.Captured as C
from Prim.Native.Nat use ℕ
from RattleReference.Encoding.BuiltIn use Definition
from std.List use List, [], ◌∷◌
from std.Path use refl, ◌≡◌
abbrev actual : List (List ℕ × ℕ) × List Definition
actual = """+raw+"""
pub exact_whole_mir : actual ≡ (("""+name+""", C.entry) ∷ [], RattleReference.Encoding.BuiltIn.of_code C.entry C.function ∷ C.definitions)
exact_whole_mir = refl
""")
(src/"Mir.antt").write_bytes((here/"Mir.antt").read_bytes())
(src/"Lib.antt").write_text("pub mod Captured\npub mod Match\npub mod Mir\n")
for module in ("Match","Mir"):
    with (out/f"{module}.log").open("w") as log:
        subprocess.run([checker,"check","--no-cache",str(src/f"{module}.antt")],stdout=log,stderr=subprocess.STDOUT,check=True)
    print((out/f"{module}.log").read_text().splitlines()[-1],flush=True)
print("Exact frontend shape and full captured MIR matched, entry",entry,flush=True)
