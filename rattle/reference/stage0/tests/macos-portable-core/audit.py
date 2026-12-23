#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Inventory declared portability surface (names, not semantic coverage)."""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
p = argparse.ArgumentParser()
p.add_argument("--rattle-root", type=Path, required=True)
args = p.parse_args()
root = args.rattle_root.resolve()
def sourcefiles(name):
    return sorted((root / "library" / name / "src").rglob("*.rt"))
def names(files, attr):
    return sorted({n for f in files for n in re.findall(r'#\['+attr+r'\s*=\s*"([^"]+)"\]',f.read_text())})
mini = [root / "bootstrap/apple/core.rt"]
full_intrinsics = set(names(sourcefiles("core"),"intrinsic"))
mini_intrinsics = set(names(mini,"intrinsic"))
std_calls = set(names(sourcefiles("std"),"system_call"))
mini_calls = set(names(mini,"system_call"))
def allowlist(name):
    rows = (root / "bootstrap" / name).read_text().splitlines()
    return dict(total=len(rows), core_rows=sorted(Counter(r for r in rows if r.startswith("core::")).items()),
                core_count=sum(r.startswith("core::") for r in rows))
print(json.dumps(dict(
    libraries={n:dict(files=len(sourcefiles(n)),source_bytes=sum(f.stat().st_size for f in sourcefiles(n)))
        for n in ("core","os","access","heap","global","alloc","std")},
    core_intrinsic_names=dict(original=len(full_intrinsics),mini=len(mini_intrinsics),
        common=len(full_intrinsics&mini_intrinsics),not_declared_in_mini=sorted(full_intrinsics-mini_intrinsics)),
    syscall_names=dict(std=len(std_calls),mini=len(mini_calls),common=len(std_calls&mini_calls)),
    upstream_allowlists={name:allowlist(name) for name in ("skipped","uncompiled")},
    note="Name inventory only: an absent declaration may already have native lowering; identical call names do not establish Darwin/Linux ABI or proof compatibility."
),indent=2))
