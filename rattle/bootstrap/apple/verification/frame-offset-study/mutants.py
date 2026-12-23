# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Show that all four eligibility guards are necessary by checking mutations."""
import json
import os
from pathlib import Path
import subprocess
import tempfile

base = Path(__file__).resolve().parents[3] / 'arm64/backend'
original = (base / 'src/FrameOffsets.antt').read_text()
config = json.loads((base / 'antt-project.json').read_text())
config['name'] = 'FrameMutant'
config['mounts'] = {k: str((base / v).resolve()) for k, v in config['mounts'].items()}
config['mounts']['RattleMiniArm64'] = str(base)
mutations = (
    ('depth', 'leb depth frame &&', 'true &&', '64 321 Bits8'),
    ('width', 'leb bytes depth &&', 'true &&', '65 1 Bits64'),
    ('alignment', 'eqb (offset % bytes) 0 &&', 'true &&', '64 9 Bits64'),
    ('range', 'ltb (offset / bytes) 4096', 'true', '32520 8 Bits64'),
)
with tempfile.TemporaryDirectory(prefix='rattled-frame-mutants-') as tmp:
    for name, old, new, args in mutations:
        assert original.count(old) == 1
        dest = Path(tmp) / name
        (dest / 'src').mkdir(parents=True)
        (dest / 'antt-project.json').write_text(json.dumps(config))
        text = original.replace(old, new).replace('from std.Bool use ◌&&◌', 'from std.Bool use true, ◌&&◌')
        text = text.replace('from Rattle.assembler.specs.Instructions use Width', 'from Rattle.assembler.specs.Instructions use Width, Bits8, Bits64')
        text = text.replace('from std.Option use Option', 'from std.Option use Option, none\nfrom std.Path use refl, ◌≡◌')
        text += f'\npub rejected : offset_for {args} ≡ none\nunfolding offset_for\nrejected = refl\n'
        (dest / 'src/Lib.antt').write_text(text)
        result = subprocess.run([os.environ['ANTT'], 'check', str(dest / 'src')], capture_output=True, text=True)
        log = result.stdout + result.stderr
        assert result.returncode == 1 and 'TypeMismatch: in `rejected`' in log and '1 rejected, 0 with holes' in log, (name, log)
        print(f'{name}: expected counterexample, {args}')
