#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Each changed instruction must reject a genuine existing theorem."""
from pathlib import Path
import os
import subprocess
import tempfile

here = Path(__file__).resolve().parent
checker = os.environ["ANTT"]
source = (here / "src/Lib.antt").read_text()
pairs = [
    ("c1 ← word_step rights 0x1b0c356b cpu", "c1 ← word_step rights 0x1b0d356b cpu", "exact_instruction_chain"),
    ("word_step rights 0x54ffff81 c4", "word_step rights 0x54ffff80 c4", "exact_instruction_chain"),
    ("c3 ← word_step rights 0x0b080148 c2", "c3 ← word_step rights 0xb9000008 c2", "scalar_step_memory")
]
# Temporary sibling project preserves the real relative mounts.
with tempfile.TemporaryDirectory(prefix="adler-mutation-", dir=here.parent) as td:
    root = Path(td)
    (root / "src").mkdir()
    (root / "antt-project.json").write_bytes((here / "antt-project.json").read_bytes())
    for old, new, theorem in pairs:
        assert source.count(old) == 1
        target = root / "src/Lib.antt"
        target.write_text(source.replace(old, new))
        r = subprocess.run([checker, "check", str(target)], text=True, capture_output=True)
        result = r.stdout + r.stderr
        assert r.returncode != 0 and f"in `{theorem}`" in result and "TypeMismatch" in result, result
        print(f"Rejected mutation {new}: {theorem}")
