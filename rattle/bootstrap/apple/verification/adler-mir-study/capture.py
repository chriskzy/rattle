#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Lower the real fixture, require exact captured function shape, prove binding.

The untrusted textual extraction is checked against the fresh complete typed
MIR returned by lower_exports. Optional relocatable object emission or verification uses the existing full object proof; no Stage0 build.
"""
from pathlib import Path
import argparse
import hashlib
import json
import os
import re
import subprocess
import struct
import sys
import shutil
import tempfile
import time

here = Path(__file__).resolve().parent
apple = here.parent.parent
loop_project = here.parent / "loop-prefix-study"
machine = here.parent / "adler-residency-study"
checker = os.environ["ANTT"]
parser = argparse.ArgumentParser()
parser.add_argument("source",nargs="?",type=Path,default=here/"block.rt")
action = parser.add_mutually_exclusive_group()
action.add_argument("--emit",type=Path)
action.add_argument("--verify",type=Path)
schedule=parser.add_mutually_exclusive_group()
schedule.add_argument("--grouped",action="store_true",help="prove the exact four-step weighted schedule")
schedule.add_argument("--vector4",action="store_true",help="prove the full-model delayed four-lane schedule")
schedule.add_argument("--vector24",action="store_true",help="prove the full-model delayed twenty-four-lane schedule")
schedule.add_argument("--vector32",action="store_true",help="prove the full-model delayed thirty-two-lane UDOT schedule")
schedule.add_argument("--window32",action="store_true",help="prove the reverse-window initialized thirty-two-lane UDOT schedule")
schedule.add_argument("--scalar",action="store_true",help="prove the original scalar schedule (default)")
options = parser.parse_args()
if (options.vector4 or options.vector24 or options.vector32 or options.window32) and not (options.emit or options.verify):
    parser.error("--vector4/--vector24/--vector32/--window32 requires --emit or --verify of actual Mach-O bytes")
source = options.source.resolve()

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
if not match or match[2]!=match[3]: raise ValueError("Refused: export or source shape changed")
entry = match[2]; name = match[1]
raw = raw.removeprefix("accepted ").strip()
a = raw.index("record {generics"); depth=0
for i in range(a,len(raw)):
    if raw[i]=="{": depth+=1
    if raw[i]=="}":
        depth-=1
        if depth==0: break
function=raw[a:i+1]; tail=raw[i+1:]
if not tail.startswith(" ∷ ") or not tail.endswith(")"): raise ValueError("Refused: incomplete definition tail")
tail=tail[3:-1]
digest=hashlib.sha256(function.encode()).hexdigest()
if digest!="40d2d56b3e8edd66718544a5ffac641efcbbde732d2ec0004fe0b04311c00ba8": raise ValueError(f"Refused: exact MIR changed: {digest}")
body=function.split("; body = ",1)[1][:-1]
start=body.index("RattleLanguage.Syntax.loop (")+len("RattleLanguage.Syntax.loop (")
i=start; depth=1
while depth:
    depth+=(body[i]=="(")-(body[i]==")"); i+=1
loop=body[start:i-1]
if function.count(loop)!=1: raise ValueError("Refused: nonunique loop body")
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
abbrev pub mir : List (List ℕ × ℕ) × List Definition
mir = (("""+name+""", entry) ∷ [], RattleReference.Encoding.BuiltIn.of_code entry function ∷ definitions)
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
modules = ("Small","Direct","Abi") + (("GroupMath","GroupMachine","GroupDirect") if options.grouped else ())
if options.vector4 or options.vector24 or options.vector32 or options.window32:
    modules += ("GroupMath","VectorExport","PackedFour","LaneFour","VectorHot","VectorTrace","VectorProgram")
if options.vector24:
    modules += ("AffineGeneral","Lane24","VectorUnit","Hot24","WideReduce","WideInit","WideFinish","WideTrace","WideLoop","WideProgram")
if options.vector32 or options.window32:
    modules += ("AffineGeneral","Lane32","Dot32Math","Dot32Hot","Dot32Init","Dot32Finish","Dot32Trace","Dot32Loop","Dot32Program")
if options.window32:
    modules += ("RevWindow","DotWindowInit","StraightSegment","DotWindowTrace","DotWindowLoop","DotWindowProgram")
for module in modules:
    (src/f"{module}.antt").write_bytes((here/f"{module}.antt").read_bytes())

def check_module(module):
    with (out/f"{module}.log").open("w") as log:
        subprocess.run([checker,"check","--no-cache",str(src/f"{module}.antt")],stdout=log,stderr=subprocess.STDOUT,check=True)
    receipt=(out/f"{module}.log").read_text().splitlines()[-1]
    if not re.search(r"\b[1-9]\d* declaration\(s\) admitted, 0 rejected, 0 with holes;",receipt):
        raise ValueError(f"Refused: incomplete proof receipt for {module}: {receipt}")
    print(receipt,flush=True)

def check_project(expected_modules):
    """A single cold whole-project check; require every inventoried local module."""
    expected = { (src / f"{name}.antt").resolve() for name in expected_modules }
    actual = {path.resolve() for path in src.glob("*.antt")}
    if actual != expected:
        raise ValueError("Refused: generated proof module inventory differs")
    jobs = int(os.environ.get("RATTLE_ADLER_PROOF_JOBS", "1"))
    if jobs < 1:
        raise ValueError("Refused: invalid proof job count")
    started = time.perf_counter()
    with (out/"Whole.log").open("w") as log:
        subprocess.run([checker,"check","--no-cache","-j",str(jobs),str(out)],stdout=log,stderr=subprocess.STDOUT,check=True)
    receipt = (out/"Whole.log").read_text()
    if re.search(r"undetermined implicit",receipt,re.IGNORECASE):
        raise ValueError("Refused: undetermined implicit in whole proof")
    rows = {}
    for match in re.finditer(r"^(.*\.antt): (\d+) declaration\(s\) admitted, (\d+) rejected, (\d+) with holes(?:;|$)",receipt,re.MULTILINE):
        path = Path(match.group(1)).resolve()
        if path in expected:
            counts = tuple(map(int,match.groups()[1:]))
            if path in rows or counts[1:] != (0,0) or (path.name != "Lib.antt" and counts[0] < 1):
                raise ValueError(f"Refused: incomplete whole receipt for {path.name}")
            rows[path] = counts
    if rows.keys() != expected:
        raise ValueError("Refused: missing whole-project local proof receipt")
    count = sum(n[0] for n in rows.values())
    summary = re.search(r"library `AdlerMirStudy`: (\d+) module\(s\), (\d+) declaration\(s\) admitted, 0 not,",receipt)
    if not summary or tuple(map(int,summary.groups())) != (len(expected),count):
        raise ValueError("Refused: whole-project inventory summary differs")
    print(f"Whole cold proof: {len(expected)} local modules, {count} declarations, 0 rejected, 0 holes; {time.perf_counter()-started:.3f}s",flush=True)


# Object materialization is guarded by the actual typed source shape and
# proven compositional certificate. No bytes are installed before proof.
if options.emit or options.verify:
    artifact = options.verify.resolve() if options.verify else (out/"candidate.o")
    if options.emit:
        assembly="adler-window32.s" if options.window32 else ("adler-vector32.s" if options.vector32 else ("adler-vector24.s" if options.vector24 else ("adler-vector4.s" if options.vector4 else ("adler-group.s" if options.grouped else "adler.s"))))
        subprocess.run(["xcrun","--sdk","macosx","clang","-target","arm64-apple-macos11.0",
                        "-c","-x","assembler",str(here/assembly),"-o",str(artifact)],check=True)
    raw_file=artifact.read_bytes()
    if len(raw_file)%4: raise ValueError("Refused: partial object word")
    words=struct.unpack("<"+"I"*(len(raw_file)//4),raw_file)
    file="[\n"+"".join("  [ "+", ".join(map(str,words[i:i+64]))+" ],\n" for i in range(0,len(words),64))+"]"
    if options.vector4 or options.vector24 or options.vector32 or options.window32:
        def byte_template(module, actual):
            template=(here/f"{module}.antt.in").read_text()
            if template.count("@FILE@")!=1:
                raise ValueError("Refused: malformed vector byte proof template")
            (src/f"{module}.antt").write_text(template.replace("@FILE@",actual))
        if options.vector24 or options.vector32 or options.window32:
            # The prior four-lane certificate supplies reusable scalar tail lemmas.
            # Build its independent exact byte fixture; do not bind it to the new object.
            previous = out/"vector4-reference.o"
            subprocess.run(["xcrun","--sdk","macosx","clang","-target","arm64-apple-macos11.0",
                            "-c","-x","assembler",str(here/"adler-vector4.s"),"-o",str(previous)],check=True)
            prior=previous.read_bytes()
            if len(prior)%4: raise ValueError("Refused: partial reference object word")
            prior_words=struct.unpack("<"+"I"*(len(prior)//4),prior)
            prior_file="[\n"+"".join("  [ "+", ".join(map(str,prior_words[i:i+64]))+" ],\n" for i in range(0,len(prior_words),64))+"]"
            byte_template("VectorBytes",prior_file)
            if options.window32:
                prior32 = out/"vector32-reference.o"
                subprocess.run(["xcrun","--sdk","macosx","clang","-target","arm64-apple-macos11.0",
                                "-c","-x","assembler",str(here/"adler-vector32.s"),"-o",str(prior32)],check=True)
                raw32=prior32.read_bytes()
                if len(raw32)%4: raise ValueError("Refused: partial mode5 object word")
                words32=struct.unpack("<"+"I"*(len(raw32)//4),raw32)
                file32="[\n"+"".join("  [ "+", ".join(map(str,words32[i:i+64]))+" ],\n" for i in range(0,len(words32),64))+"]"
                byte_template("Dot32Bytes",file32)
                byte_template("DotWindowBytes",file)
            else:
                byte_template("Dot32Bytes" if options.vector32 else "WideBytes",file)
        else:
            byte_template("VectorBytes",file)

if options.vector4 or options.vector24 or options.vector32 or options.window32:
    modules += ("VectorBytes",)
if options.vector24:
    modules += ("WideBytes",)
if options.vector32 or options.window32:
    modules += ("Dot32Bytes",)
if options.window32:
    modules += ("DotWindowBytes",)
(src/"Lib.antt").write_text("pub mod Captured\npub mod Match\npub mod Mir\n"+"".join(f"pub mod {module}\n" for module in modules))
if (options.vector4 or options.vector24 or options.vector32 or options.window32) and os.environ.get("RATTLE_ADLER_WHOLE_CHECK") == "1":
    check_project(("Captured","Match","Mir","Lib")+modules)
else:
    for module in ("Match","Mir")+modules:
        check_module(module)
print("Exact frontend shape and full captured MIR matched, entry",entry,flush=True)

if (options.emit or options.verify) and not (options.vector4 or options.vector24 or options.vector32 or options.window32):
    with (src/"Lib.antt").open("a") as header: header.write("pub mod Object\n")
    object_proof = """use RattleApple as A
use AdlerMirStudy.Captured as C
use AdlerMirStudy.Direct as D
use AdlerMirStudy.Small as S
use RattleApple.Word as Wd
from RattleApple.MachO use mac, relocatable, File
from RattleLanguage.Syntax use u32
from std.List use List, [], ◌∷◌
from std.Option use some
from std.Path use refl
abbrev pub file : File
file = """+file+"""
pub compiled : A.ImplementsExports mac C.mir relocatable file
compiled = A.verified_exports mac C.mir relocatable file omega
 (A.cons_export
   (A.verified_export_direct mac C.mir relocatable C.entry [ 97,100,108,101,114,95,98,108,111,99,107 ]
    file D.params (some (Wd.k_int u32)) S.text
    refl refl refl refl C.function C.function_exact refl D.direct)
   A.no_exports) refl
"""
    if options.grouped:
        object_proof=object_proof.replace("AdlerMirStudy.Direct as D","AdlerMirStudy.GroupDirect as D").replace("AdlerMirStudy.Small as S","AdlerMirStudy.GroupMachine as S")
    (src/"Object.antt").write_text(object_proof)
    check_module("Object")

if options.emit or options.verify:
    print("Verified object SHA-256",hashlib.sha256(raw_file).hexdigest(),flush=True)
    if options.emit:
        target=options.emit.absolute()
        if target.resolve()==source or (target.exists() and target.samefile(source)):
            raise ValueError("Refused: source and output are the same")
        # Atomic replacement of the requested output; no partial artefact.
        with tempfile.NamedTemporaryFile(dir=target.parent,delete=False) as handle:
            handle.write(raw_file)
            tmp=Path(handle.name)
        try:
            os.chmod(tmp,0o644)
            os.replace(tmp,target)
        finally:
            if tmp.exists():tmp.unlink()
