# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import json, os, shutil, subprocess, tempfile
from pathlib import Path
study = Path(__file__).resolve().parent
apple = study.parents[1]
with tempfile.TemporaryDirectory(prefix='madd-mutants-') as folder:
    for name,file,before,after,failed in [
        ('madd-incorrect-addend','Arm64.antt','x acc + x left * x right % 2 ^ bits_of wide','x acc + x left * x right % 2 ^ bits_of wide + 1','madd_decode_sound'),
        ('duplicate-product','Scalar.antt','not (eqb acc tmp) && (addition || subtraction)','(addition || subtraction)','duplicate_kept'),
        ('subtract-reversed','Scalar.antt','let subtraction = eqb add_word expected_sub && eqb aright tmp','let subtraction = eqb add_word expected_sub && (eqb aright tmp || eqb aleft tmp)','wrong_sub_kept'),
    ]:
        root=Path(folder)/name; m=root/'apple'; shutil.copytree(apple/'src',m/'src')
        config=json.loads((apple/'antt-project.json').read_text());config['mounts']={k:str((apple/v).resolve()) for k,v in config['mounts'].items()};(m/'antt-project.json').write_text(json.dumps(config))
        source=(m/'src'/file).read_text();assert source.count(before)==1;(m/'src'/file).write_text(source.replace(before,after))
        guard=root/'guard';shutil.copytree(study/'src',guard/'src');config=json.loads((study/'antt-project.json').read_text());config['mounts']={k:str((study/v).resolve()) for k,v in config['mounts'].items()};config['mounts']['RattleApple']=str(m);(guard/'antt-project.json').write_text(json.dumps(config))
        r=subprocess.run([os.environ['ANTT'],'check','--no-cache',str(guard/'src/Lib.antt')],capture_output=True,text=True);log=r.stdout+r.stderr
        assert r.returncode==1 and f'in `{failed}`' in log and '0 with holes' in log,(name,log)
        print(name,'rejected')
