# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Explicit plausible but false optimization identities must be rejected."""
import os
from pathlib import Path
import subprocess
import tempfile

mutants = {
    'undersized_reciprocal': 'theorem wrong (n : Nat) (h : n < 4294967296) : n / 3 = n * 2863311530 / 8589934592 := by omega',
    'signed_shift_no_bias': 'theorem wrong (x : BitVec 32) : x.sdiv 8 = x.sshiftRight 3 := by bv_decide',
    'wrong_triangle': 'theorem wrong (n : Nat) : n * (n - 1) / 2 = n * (n + 1) / 2 := by omega',
}
with tempfile.TemporaryDirectory(prefix='lean-arithmetic-mutants-') as folder:
    for name, theorem in mutants.items():
        p = Path(folder) / f'{name}.lean'
        p.write_text('import Std.Tactic\n' + theorem + '\n')
        r = subprocess.run([os.environ['LEAN'], str(p)], capture_output=True, text=True)
        log = r.stdout + r.stderr
        assert r.returncode != 0 and ('could not prove' in log or 'counterexample' in log.lower() or 'omega' in log), (name, log)
        print(name, 'rejected')
