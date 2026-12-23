# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Require exact-width bitfield, ABI input, and terminal-return guards."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

study=Path(__file__).resolve().parent
apple=study.parents[1]
with tempfile.TemporaryDirectory(prefix="apple-rotate-mutants-") as directory:
    for name,file,before,after,failed in [
        ("abi","Scalar.antt","| [ p ] ↦ only_if (eqb_kind p kind) p","| [ p ] ↦ some kind","wrong_param_kept"),
        ("narrow_source","Scalar.antt","ltb 0 dest && ltb dest 16 && eqb src 0 && ltb shift w","ltb 0 dest && ltb dest 16 && ltb src 31 && ltb shift w","wrong_narrow_source_kept"),
        ("return","Scalar.antt","&& same_bytes code (Arm64.ror_immediate wide dest src shift ++ Arm64.move wide 0 dest ++ Arm64.ret)","", "wrong_move_kept"),
        ("ror_width","Arm64.antt","ltb dest 31 && ltb src 31 && ltb shift (bits_of wide) &&","ltb dest 31 && ltb src 31 &&", "invalid_ror_width_kept"),
    ]:
        root=Path(directory)/name
        mutated=root/"apple"
        shutil.copytree(apple/"src",mutated/"src")
        cfg=json.loads((apple/"antt-project.json").read_text())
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
