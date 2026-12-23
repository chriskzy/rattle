# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Check the decoder and arithmetic proofs reject wrong multiplication/reciprocal."""
import json, os, shutil, subprocess, tempfile
from pathlib import Path
base=Path(__file__).resolve().parents[2]
config=json.loads((base/'antt-project.json').read_text())
config['mounts']={k:str((base/v).resolve()) for k,v in config['mounts'].items()}
with tempfile.TemporaryDirectory(prefix='rattled-magic-mutants-') as folder:
    for name,module,old,new,theorem in [
        ('umull','Arm64', '(x left % 2 ^ 32) * (x right % 2 ^ 32))\n\npub decode_umull_sound', '(x left % 2 ^ 32) + (x right % 2 ^ 32))\n\npub decode_umull_sound', 'decode_umull_sound'),
        ('reciprocal','Word','(a * 2863311531 % 2 ^ 64) / 2 ^ 33 ≡ a / 3','(a * 2863311530 % 2 ^ 64) / 2 ^ 33 ≡ a / 3','udiv3_magic32'),
    ]:
        d=Path(folder)/name;shutil.copytree(base/'src',d/'src');(d/'antt-project.json').write_text(json.dumps(config))
        f=d/'src'/f'{module}.antt';s=f.read_text();assert s.count(old)==1;f.write_text(s.replace(old,new))
        r=subprocess.run([os.environ['ANTT'],'check','--no-cache',str(f)],capture_output=True,text=True)
        log=r.stdout+r.stderr
        assert r.returncode==1 and f'in `{theorem}`' in log and 'rejected, 0 with holes' in log,(name,log)
        print(name,'mutation rejected')
