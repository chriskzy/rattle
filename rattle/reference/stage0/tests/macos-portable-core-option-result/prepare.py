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

# Preserve exact selected method spans and their original contracts.
# Close/reopen only impl containers where unrelated closure/panic/Clone
# methods are intentionally unselected.
def raw_slice(source, label, start, end):
    value = exact_slice(source, "core/" + label + ".raw", start, end)
    return value

option1 = raw_slice("library/core/src/option.rt", "option-borrow",
    b"impl<T> Option<T> {\n    #[inline]\n    pub const fn is_some", b"    #[inline]\n    #[track_caller]\n    pub const fn unwrap")
option2 = raw_slice("library/core/src/option.rt", "option-edit",
    b"    #[inline]\n    pub fn replace(&mut self", b"// ---- Making one option from another")
# option-edit includes original first impl's closing brace and full unwrap_or impl.
option3 = raw_slice("library/core/src/option.rt", "option-ok-or",
    b"    #[inline]\n    pub fn ok_or<E: Drop>", b"    #[inline]\n    pub fn ok_or_else")
option4 = raw_slice("library/core/src/option.rt", "option-and-or",
    b"    #[inline]\n    pub fn and<U: Drop>", b"    #[inline]\n    pub fn filter<F: FnOnce")
option5 = raw_slice("library/core/src/option.rt", "option-copied",
    b"impl<T> Option<&T> {\n    #[inline]\n    pub fn copied", b"    #[inline]\n    pub fn cloned")
op_parts = [b"use crate::{mem, Drop};\n", option1, option2,
            b"impl<T> Option<T> {\n", option3, b"}\nimpl<T: Drop> Option<T> {\n",
            option4, b"}\n", option5, b"}\n"]
op = b"".join(op_parts)
(out / "core/portable_option.rt").write_bytes(op)
receipts.append(dict(output="core/portable_option.rt",output_sha256=sha(op),
    original_spans=["option-borrow","option-edit","option-ok-or","option-and-or","option-copied"],
    glue=["use crate::{mem, Drop};","impl<T> Option<T> {","} impl<T: Drop> Option<T> {","}","}"]))
combine = exact_slice("library/core/src/option/combine.rt", "core/portable_combine.rt", None,None)
combine_glue = b"\nuse crate::Drop;\n"
(out / "core/portable_combine.rt").write_bytes(combine + combine_glue)
receipts[-1].update(output_sha256=sha(combine+combine_glue),appended_glue=combine_glue.decode())

result1 = raw_slice("library/core/src/result.rt", "result-basic",
    b"impl<T, E> Result<T, E> {\n    #[inline]\n    pub const fn is_ok", b"    #[inline]\n    pub fn unwrap_or_else")
result2 = raw_slice("library/core/src/result.rt", "result-and-or",
    b"impl<T: Drop, E: Drop> Result<T, E> {", b"impl<T, E> Result<&T, E> {")
res_glue = b"use crate::Drop;\n"
result = res_glue + result1 + b"}\n" + result2
(out / "core/portable_result.rt").write_bytes(result)
receipts.append(dict(output="core/portable_result.rt",output_sha256=sha(result),
    original_spans=["result-basic","result-and-or"],glue=["use crate::Drop;","}"]))

replace = raw_slice("library/core/src/mem.rt", "mem-replace",
    b"#[inline]\npub const fn replace<", b"pub fn take<T: Default>")
drop = raw_slice("library/core/src/mem.rt", "mem-drop",
    b"#[inline]\npub fn drop<T: Drop>", b"/// Leaks a value. It asks")
loads = raw_slice("library/core/src/intrinsics.rt", "intrinsic-load-store",
    b"#[intrinsic = \"load\"]", b"/// At any address.")
exact_slice("library/core/src/ops.rt", "core/portable_drop.rt",
            b"/// A type without this is linear", b"impl<'a, level m, T> Drop<m> for &'a pin mut T")
mini = (root / "bootstrap/apple/core.rt").read_bytes()
mem_anchor = b"    pub const fn align_of<T>() -> usize;\n"
intrinsics_anchor = b"    pub const fn truncating_cast<From, To>(a: From) -> To;\n"
assert mini.count(mem_anchor) == 1 and mini.count(intrinsics_anchor) == 1
mem_glue = b"\nuse crate::{intrinsics, Drop};\n" + replace + drop
core = mini.replace(mem_anchor, mem_anchor + mem_glue).replace(intrinsics_anchor,intrinsics_anchor+loads)
glue = b"\nmod portable_drop;\npub use portable_drop::Drop;\nmod portable_option;\nmod portable_combine;\nmod portable_result;\n"
(out / "core/lib.rt").write_bytes(core + glue)
receipts.append(dict(source="bootstrap/apple/core.rt",
                     source_sha256=sha(mini), start=0, end_exclusive=len(mini),
                     output="core/lib.rt", output_sha256=sha(core + glue),
                     exact_insertions=["mem-replace","mem-drop","intrinsic-load-store"],
                     anchors=[mem_anchor.decode(),intrinsics_anchor.decode()],
                     mem_glue_prefix="use crate::{intrinsics, Drop};",appended_glue=glue.decode()))
shutil.copyfile(Path(__file__).with_name("main.rt"), out / "app/main.rt")
(out / "crates").write_text("core core/lib.rt\napp app/main.rt core\n")
(out / "skipped.allow").touch()
(out / "uncompiled.allow").touch()
(out / "source-receipts.json").write_text(json.dumps(receipts, indent=2) + "\n")
print(out)
