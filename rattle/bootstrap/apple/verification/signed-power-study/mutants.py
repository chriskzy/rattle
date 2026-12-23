# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Reject missing supported-width or exact machine-shape guards."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

study = Path(__file__).resolve().parent
apple = study.parents[1]
with tempfile.TemporaryDirectory(prefix="signed-power-mutants-") as directory:
    for name, file, before, after, failed in [
        ("signed_width","Word.antt","ltb k (bits - 1) && eqb (2 ^ k) value", "eqb (2 ^ k) value","signbit32_kept"),
        ("div_return","Scalar.antt","cond (same_bytes code (quot ++ finish))","cond (eqb (length code) 20)","wrong_move_kept"),
        ("rem_return","Scalar.antt","only_if (same_bytes code (quot ++ Arm64.sub_lsl_op wide dest left dest shift ++ finish))","only_if (eqb (length code) 24)","mismatched_shift_kept"),
        ("shift_range","Arm64.antt","ltb 0 shift && ltb shift (bits_of wide)) tt) λ _.","ltb 0 shift) tt) λ _.","invalid_shift_kept"),
    ]:
        root = Path(directory)/name
        mutated = root/"apple"
        shutil.copytree(apple/"src",mutated/"src")
        cfg = json.loads((apple/"antt-project.json").read_text())
        cfg["mounts"]={k:str((apple/v).resolve())for k,v in cfg["mounts"].items()}
        (mutated/"antt-project.json").write_text(json.dumps(cfg))
        target=mutated/"src"/file
        source=target.read_text()
        assert source.count(before)==1,(name,source.count(before))
        target.write_text(source.replace(before,after))
        guard=root/"guard"
        shutil.copytree(study/"src",guard/"src")
        cfg=json.loads((study/"antt-project.json").read_text())
        cfg["mounts"]={k:str((study/v).resolve())for k,v in cfg["mounts"].items()}
        cfg["mounts"]["RattleApple"]=str(mutated)
        (guard/"antt-project.json").write_text(json.dumps(cfg))
        run=subprocess.run([os.environ["ANTT"],"check","--no-cache",str(guard/"src"/"Lib.antt")],capture_output=True,text=True)
        log=run.stdout+run.stderr
        assert run.returncode==1 and f"in `{failed}`" in log and "0 with holes" in log,(name,log)
        print(name,"mutation refused")
