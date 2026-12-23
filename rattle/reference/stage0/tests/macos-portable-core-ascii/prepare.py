#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Assemble a deliberately bounded Apple core candidate from original code.

This adds a named subset to the existing Apple bootstrap core. It does not
modify either original source; it does not supply stubs or pretend that
unselected modules were compiled. Every added body/contract is unchanged
source bytes with recorded origin, offsets and SHA-256.
"""
import argparse
import hashlib
import json
from pathlib import Path
import shutil

parser = argparse.ArgumentParser()
parser.add_argument("--rattle-root", type=Path, required=True,
                    help="Rattle directory containing bootstrap/ and library/")
parser.add_argument("--out", type=Path, required=True,
                    help="New directory for generated core and smoke application")
args = parser.parse_args()
root = args.rattle_root.resolve()
out = args.out.resolve()
if out.exists() and any(out.iterdir()):
    raise SystemExit("refusing to overwrite an existing nonempty candidate")
(out / "core").mkdir(parents=True, exist_ok=True)
(out / "app").mkdir(exist_ok=True)
sha = lambda b: hashlib.sha256(b).hexdigest()
receipts = []

def exact_slice(source: str, destination: str, start: bytes | None, end: bytes | None) -> bytes:
    original = (root / source).read_bytes()
    lo, hi = 0, len(original)
    if start is not None:
        assert original.count(start) == 1, f"ambiguous start in {source}"
        lo = original.index(start)
    if end is not None:
        assert original.count(end) == 1, f"ambiguous end in {source}"
        hi = original.index(end, lo)
    selected = original[lo:hi]
    (out / destination).write_bytes(selected)
    receipts.append(dict(source=source, source_sha256=sha(original),
                         start=lo, end_exclusive=hi, output=destination,
                         output_sha256=sha(selected)))
    return selected

# Exact byte methods, private shared helper, and complete digit table.
# The subsequent char-specific methods depend on full Unicode scalar
# conversion; deliberately not part of this lexical-byte smoke.
exact_slice("library/core/src/char/ascii.rt", "core/ascii.rt", None, b"macro_rules! classes")
# Actual source Drop contract and language-provided Copy/mutable-reference
# implementations. No no-op impl or changed ghost contract is supplied.
exact_slice("library/core/src/ops.rt", "core/portable_drop.rt",
            b"/// A type without this is linear", b"impl<'a, level m, T> Drop<m> for &'a pin mut T")
mini = (root / "bootstrap/apple/core.rt").read_bytes()
glue = b"\nmod portable_drop;\npub use portable_drop::Drop;\nmod ascii;\npub fn test_digit_value(byte: u8) -> u8 { ascii::digit_value(byte) }\n"
(out / "core/lib.rt").write_bytes(mini + glue)
receipts.append(dict(source="bootstrap/apple/core.rt",
                     source_sha256=sha(mini), start=0, end_exclusive=len(mini),
                     output="core/lib.rt", output_sha256=sha(mini + glue),
                     appended_glue=glue.decode()))
shutil.copyfile(Path(__file__).with_name("main.rt"), out / "app/main.rt")
(out / "crates").write_text("core core/lib.rt\napp app/main.rt core\n")
(out / "skipped.allow").touch()
(out / "uncompiled.allow").touch()
(out / "source-receipts.json").write_text(json.dumps(receipts, indent=2) + "\n")
print(out)
