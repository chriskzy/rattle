# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""The repeat proof must not replay the first state after later iterations."""
import json
import os
from pathlib import Path
import subprocess
import tempfile

study = Path(__file__).resolve().parent
config = json.loads((study / 'antt-project.json').read_text())
config['mounts'] = {k: str((study / v).resolve()) for k, v in config['mounts'].items()}
source = (study / 'src/Machine63.antt').read_text()
original = '(one n (omega only bound))'
assert source.count(original) == 1
with tempfile.TemporaryDirectory(prefix='loop-prefix-mutant-') as folder:
    d = Path(folder)
    (d / 'src').mkdir()
    (d / 'antt-project.json').write_text(json.dumps(config))
    (d / 'src/Lib.antt').write_text(source.replace(original, '(one zero (omega only bound))'))
    proc = subprocess.run([os.environ['ANTT'], 'check', '--no-cache', str(d / 'src/Lib.antt')],
                          capture_output=True, text=True)
    log = proc.stdout + proc.stderr
    assert proc.returncode == 1 and 'TypeMismatch: in `repeat_bounded`' in log and 'rejected, 0 with holes' in log, log
    print('Incorrect repeated prefix rejected')
