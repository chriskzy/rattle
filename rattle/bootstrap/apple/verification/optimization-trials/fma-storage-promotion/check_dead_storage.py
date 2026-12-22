#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Check dead-home proof study in a fresh independent project.

The source backend is not edited, the appended theorem is not selected by
the compiler, and no machine image is built. The actual existing allocation
proof remains intact. This script pins the backend source to the proof base.
"""
from pathlib import Path
import argparse,hashlib,json,shutil,subprocess

HERE=Path(__file__).resolve().parent
EXPECTED="a66e5b9644f8ca8708a2301a49376a2c9489f34735a50e5c6b656e44af89a878"

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("output",type=Path)
    ap.add_argument("checker",type=Path)
    args=ap.parse_args();out=args.output.resolve()
    if out.exists():raise SystemExit("fresh output required")
    rattle=HERE.parents[4]
    proof=rattle/"bootstrap/arm64/proof"
    original=proof/"src/Storage.antt"
    source=original.read_text()
    if hashlib.sha256(original.read_bytes()).hexdigest()!=EXPECTED:
        raise SystemExit("backend Storage proof changed; review and requalify this exact study")
    out.mkdir();(out/"src").mkdir()
    source=source.replace("from Prim.Native.Nat use","from FmaStoragePromotion.DeadProjection use forget, project_flow, NoDeadStraight, dead_storage_project, frees_then_project\nfrom Prim.Native.Nat use",1)
    source=source.replace("from std.Path use ap, refl, subst, sym, ◌∙◌, ◌≡◌","from std.Path use ap, refl, subst, sym, fun_ext, ◌∙◌, ◌≡◌")
    tail=(HERE/"bridge/StorageDeadProofTail.antt").read_text()
    (out/"src/StorageDeadTrial.antt").write_text(source+"\n"+tail)
    shutil.copyfile(HERE/"bridge/ReadyDead.antt",out/"src/ReadyDead.antt")
    project=json.loads((proof/"antt-project.json").read_text())
    project["name"]="DeadStorageProofStudy"
    project["mounts"]={k:str((proof/v).resolve()) for k,v in project["mounts"].items()}
    project["mounts"].update(RattleMiniArm64Proof=str(proof),FmaStoragePromotion=str(HERE))
    (out/"antt-project.json").write_text(json.dumps(project,indent=2)+"\n")
    lib=out/"src/Lib.antt"
    lib.write_text("pub mod StorageDeadTrial\npub mod ReadyDead\n")
    checker=str(args.checker.resolve())
    for module in ("StorageDeadTrial","ReadyDead"):
        run=subprocess.run([checker,"check","--no-cache","-j","1",f"src/{module}.antt"],cwd=out,capture_output=True,text=True)
        (out/(module+".log")).write_text(run.stdout+run.stderr)
        if run.returncode:raise SystemExit(f"{module} rejected; see log")
    shutil.copyfile(HERE/"bridge/RejectedDeadRead.antt",out/"src/RejectedDeadRead.antt")
    lib.write_text(lib.read_text()+"pub mod RejectedDeadRead\n")
    neg=subprocess.run([checker,"check","-j","1","src/RejectedDeadRead.antt"],cwd=out,capture_output=True,text=True)
    (out/"RejectedDeadRead.log").write_text(neg.stdout+neg.stderr)
    lib.write_text(lib.read_text().replace("pub mod RejectedDeadRead\n",""))
    if not neg.returncode or "TypeMismatch: in `impossible`" not in neg.stdout+neg.stderr:
        raise SystemExit("negative control did not fail on its dead read")
    print("cold projected-storage proof and Ready proof passed; read-dead rejection passed")
if __name__=="__main__":main()
