#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Independently check whole-body and true ARM64 Storage/Control dead-home proof seams.

No source backend edits or executable generation. Both backend input
modules are pinned. All positive proof gates are cold; the actual known
read mutation must be rejected. This is not compiler selection.
"""
from pathlib import Path
import argparse,hashlib,json,shutil,subprocess,sys

HERE=Path(__file__).resolve().parent
STORAGE="a66e5b9644f8ca8708a2301a49376a2c9489f34735a50e5c6b656e44af89a878"
CONTROL="a1c338251168bd4cbb4270317b9fbcac7f44170a2329e05c89d49d8c4a742f19"

def exact(path,sha):
    if hashlib.sha256(path.read_bytes()).hexdigest()!=sha:
        raise SystemExit(f"backend {path.name} changed; review and requalify")
    return path.read_text()

def replace_one(text,old,new):
    if text.count(old)!=1:raise SystemExit("changed proof splice")
    return text.replace(old,new,1)

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("output",type=Path);ap.add_argument("checker",type=Path)
    args=ap.parse_args();out=args.output.resolve()
    if out.exists():raise SystemExit("fresh output required")
    rattle=HERE.parents[4];proof=rattle/"bootstrap/arm64/proof"
    source=exact(proof/"src/Storage.antt",STORAGE)
    control=exact(proof/"src/Control.antt",CONTROL)
    out.mkdir();src=out/"src";src.mkdir()
    source=replace_one(source,"from Prim.Native.Nat use",
        "from FmaStoragePromotion.DeadProjection use forget, project_tree, project_flow, frees_then_project\n"
        "from FmaStoragePromotion.DeadControl use BodyProjection, dead_storage_project_whole\nfrom Prim.Native.Nat use")
    source=replace_one(source,"from std.Path use ap, refl, subst, sym, ◌∙◌, ◌≡◌",
        "from std.Path use ap, refl, subst, sym, fun_ext, ◌∙◌, ◌≡◌")
    (src/"StorageDeadWholeTrial.antt").write_text(source+"\n"+(HERE/"bridge/StorageDeadWholeProofTail.antt").read_text())
    control=replace_one(control,"from RattleMiniArm64Proof.Storage use begin, release",
        "from RattleMiniArm64Proof.Storage use begin, release\n"
        "from DeadStorageProofStudy.StorageDeadWholeTrial use begin_dead_whole\n"
        "from DeadStorageProofStudy.ReadyDead use forget_ready\n"
        "from FmaStoragePromotion.DeadProjection use forget, project_flow, continue_projected\n"
        "from FmaStoragePromotion.DeadControl use BodyProjection, loop_projects\n"
        "from FmaStoragePromotion.DeadContinuation use RespectsProjection, compose_tail, compose_block, compose_free")
    control=replace_one(control,"from RattleMiniProof.Control.Inside use Inside, ending",
        "from RattleMiniProof.Control.Inside use Inside, ending, pointer_of")
    marker="  mutual\n    unfolding compile_body compile_arms compile_statement"
    tail=(HERE/"bridge/ControlDeadWholeProofTail.antt").read_text().split("\n",1)[1]
    (src/"ControlDeadTailTrial.antt").write_text(replace_one(control,marker,tail+marker))
    shutil.copyfile(HERE/"bridge/ReadyDead.antt",src/"ReadyDead.antt")
    project=json.loads((proof/"antt-project.json").read_text());project["name"]="DeadStorageProofStudy"
    project["mounts"]={k:str((proof/v).resolve()) for k,v in project["mounts"].items()}
    project["mounts"].update(RattleMiniArm64Proof=str(proof),FmaStoragePromotion=str(HERE))
    (out/"antt-project.json").write_text(json.dumps(project,indent=2)+"\n")
    generator=[sys.executable,str(HERE/"generate_dead_whole.py"),str(HERE/"src/CompactWhole.antt")]
    subprocess.run(generator+[str(src/"Actual.antt")],check=True)
    subprocess.run(generator+[str(src/"Rejected.antt"),"388","--negative"],check=True)
    modules={"Actual":68,"StorageDeadWholeTrial":4,"ReadyDead":3,"ControlDeadTailTrial":82}
    (src/"Lib.antt").write_text("".join("pub mod "+m+"\n" for m in modules)+"pub mod Rejected\n")
    checker=str(args.checker.resolve())
    for module,count in modules.items():
        run=subprocess.run([checker,"check","--no-cache","-j","1",f"src/{module}.antt"],cwd=out,capture_output=True,text=True)
        log=run.stdout+run.stderr;(out/(module+".log")).write_text(log)
        if run.returncode or f"{count} declaration(s) admitted, 0 rejected, 0 with holes" not in log:
            raise SystemExit(f"{module} did not meet cold gate; see log")
    neg=subprocess.run([checker,"check","-j","1","src/Rejected.antt"],cwd=out,capture_output=True,text=True)
    log=neg.stdout+neg.stderr;(out/"Rejected.log").write_text(log)
    diagnostic="TypeMismatch: in "+chr(96)+"dead_388"+chr(96)
    if not neg.returncode or diagnostic not in log or "not (eqb 388 388)" not in log:
        raise SystemExit("negative whole-source read did not fail as expected")
    (src/"Lib.antt").write_text("".join("pub mod "+m+"\n" for m in modules))
    print("cold actual 68 whole candidates, Storage, Ready and Control projection gates passed; active-read negative rejected")
if __name__=="__main__":main()
