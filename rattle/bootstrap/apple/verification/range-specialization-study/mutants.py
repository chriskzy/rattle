# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Refuse missing liveness, range and control-flow guards in a temporary copy."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

study = Path(__file__).resolve().parent
apple = study.parents[1]
source = (apple / 'src/Range.antt').read_text()
with tempfile.TemporaryDirectory(prefix='range-specialization-mutants-') as directory:
    for name, before, after, failed in [
        ('liveness', '&& (eqb b.dest a.dest || dead a.dest tail)', '', 'live_later_kept'),
        ('range', 'low_consumer || (leb 3 mode && known a.left)', 'low_consumer || leb 3 mode', 'no_range_kept'),
        ('straight', 'cond (straight bytes) (scan (length bytes) mode (λ _. false) bytes) bytes', '(scan (length bytes) mode (λ _. false) bytes)', 'branch_overwrite_kept'),
        ('tail_source', '&& eqb move.dest 0 && eqb move.left producer.dest', '&& eqb move.dest 0', 'tail_wrong_move_kept'),
        ('tail_width', '&& ((wide && producer.wide && move.wide) || (not wide && not producer.wide && not move.wide))', '', 'tail_wrong_width_kept'),
        ('tail_straight', 'coalesce_register_result wide code = cond (straight code)', 'coalesce_register_result wide code = cond true', 'tail_branch_kept'),
    ]:
        assert source.count(before) == 1
        root = Path(directory) / name
        mutated = root / 'apple'
        shutil.copytree(apple / 'src', mutated / 'src')
        cfg = json.loads((apple / 'antt-project.json').read_text())
        cfg['mounts'] = {k: str((apple / v).resolve()) for k, v in cfg['mounts'].items()}
        (mutated / 'antt-project.json').write_text(json.dumps(cfg))
        (mutated / 'src/Range.antt').write_text(source.replace(before, after))
        guard = root / 'guard'
        shutil.copytree(study / 'src', guard / 'src')
        cfg = json.loads((study / 'antt-project.json').read_text())
        cfg['mounts'] = {k: str((study / v).resolve()) for k, v in cfg['mounts'].items()}
        cfg['mounts']['RattleApple'] = str(mutated)
        (guard / 'antt-project.json').write_text(json.dumps(cfg))
        run = subprocess.run([os.environ['ANTT'], 'check', '--no-cache', str(guard / 'src/Lib.antt')],
                             capture_output=True, text=True)
        log = run.stdout + run.stderr
        assert run.returncode == 1 and f'in `{failed}`' in log and '0 with holes' in log, (name,log)
        print(name, 'mutation refused')
