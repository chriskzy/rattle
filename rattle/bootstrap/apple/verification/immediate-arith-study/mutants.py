# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Check arithmetic decoder proof catches a changed semantics, no repo mutation."""
import json, os, subprocess, tempfile
from pathlib import Path
base=Path(__file__).resolve().parents[2]
source=(base/'src/Arm64.antt').read_text()
config=json.loads((base/'antt-project.json').read_text())
config['mounts']={k:str((base/v).resolve()) for k,v in config['mounts'].items()}
start=source.index('abbrev pub decode_immediate :');end=source.index('-- Arithmetic decoder correctness',start)
pre,part,post=source[:start],source[start:end],source[end:]
with tempfile.TemporaryDirectory(prefix='rattled-immediate-mutants-') as folder:
    for name,old,new in [('add','x src + imm','x src + imm + 1'),('sub','x src + size - imm','x src + size - imm + 1'),('lsl','x src * 2 ^ shift','x src * 2 ^ (shift + 1)')]:
        assert part.count(old)==1
        d=Path(folder)/name;(d/'src').mkdir(parents=True);(d/'antt-project.json').write_text(json.dumps(config));(d/'src/Lib.antt').write_text('pub mod Arm64\n');(d/'src/Arm64.antt').write_text(pre+part.replace(old,new)+post)
        r=subprocess.run([os.environ['ANTT'],'check',str(d/'src/Arm64.antt')],capture_output=True,text=True)
        log=r.stdout+r.stderr
        assert r.returncode==1 and f'in `decode_{name}_immediate_sound`' in log and '1 rejected, 0 with holes' in log,(name,log)
        print(name,'decoder mutation rejected')
