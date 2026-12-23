# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import json, os, shutil, subprocess, tempfile
from pathlib import Path
study = Path(__file__).resolve().parent
apple = study.parents[1]
mutants = [
    ('product-still-live', '&& (eqb b.dest a.dest || chain_dead a.dest tail)', '&& true', 'live_product_kept'),
    ('duplicate-product', 'ltb acc 31 && not (eqb acc a.dest)', 'ltb acc 31 && true', 'duplicate_kept'),
    ('input-rebound', '&& original_pair left3 right3 [ first.dest, dest2 ]', '&& true', 'clobbered_operand_kept'),
    ('repeated-abi-input', '(eqb a 0 || eqb b 0) && not (eqb c 0 || eqb d 0\n      || eqb e 0 || eqb f 0 || eqb g 0 || eqb h 0)', '(eqb a 0 || eqb b 0)', 'repeated_x0_not_late'),
]
with tempfile.TemporaryDirectory(prefix='madd-chain-mutants-') as folder:
    for name, before, after, rejected in mutants:
        root = Path(folder)/name
        model = root/'apple'
        shutil.copytree(apple/'src', model/'src')
        config = json.loads((apple/'antt-project.json').read_text())
        config['mounts'] = {k:str((apple/v).resolve()) for k,v in config['mounts'].items()}
        (model/'antt-project.json').write_text(json.dumps(config))
        p = model/'src/Range.antt'
        original = p.read_text()
        assert original.count(before) == 1
        p.write_text(original.replace(before, after))
        guard = root/'guard'
        shutil.copytree(study/'src', guard/'src')
        config = json.loads((study/'antt-project.json').read_text())
        config['mounts'] = {k:str((study/v).resolve()) for k,v in config['mounts'].items()}
        config['mounts']['RattleApple'] = str(model)
        (guard/'antt-project.json').write_text(json.dumps(config))
        result = subprocess.run([os.environ['ANTT'],'check','--no-cache',str(guard/'src/Lib.antt')],text=True,capture_output=True)
        log = result.stdout+result.stderr
        assert result.returncode == 1 and f'in `{rejected}`' in log and '0 with holes' in log, (name,log)
        print(name, 'rejected')
