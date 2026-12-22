# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Candidate-selection controls; actual source semantics checked by AnTT."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

HERE=Path(__file__).resolve().parent
def seq(*items):
    body="M.skip"
    for item in reversed(items):body=f"(M.seq {item} {body})"
    return body

def candidate(stmts, enabled):
    with tempfile.TemporaryDirectory() as work:
        out=Path(work);(out/"src").mkdir()
        (out/"src/Joined.antt").write_text(f"joined ctx = record (promoted ctx) {{body = {seq(*stmts)}}}\nabbrev pub dead\n")
        call=[sys.executable,str(HERE/"discover_scalar_propagation_generic.py"),work,"--all-scalar-ops"]
        if enabled:call.append("--constant-ops")
        subprocess.run(call,check=True,capture_output=True)
        return (out/"src/Propagated.antt").read_text(),json.loads((out/"propagation-receipt.json").read_text())

class ConstantPropagation(unittest.TestCase):
    c="(M.assign 2 (M.operand (M.constant (M.int M.u32) 7)))"
    copy="(M.assign 3 (M.operand (M.copy 2)))"
    binary="(M.assign 4 (M.binary (M.add M.wrapping) (M.int M.u32) (M.copy 1) (M.copy 3)))"
    def test_flag_only_and_integer_terminal(self):
        old,base=candidate([self.c,self.copy,self.binary],False)
        new,trial=candidate([self.c,self.copy,self.binary],True)
        self.assertEqual(base["constant_rewrites"],0)
        self.assertEqual(trial["constant_rewrites"],1)
        self.assertIn("(M.binary (M.add M.wrapping) (M.int M.u32) (M.copy 1) (M.constant (M.int M.u32) 7))",new)
        self.assertNotIn("(M.binary (M.add M.wrapping) (M.int M.u32) (M.copy 1) (M.constant (M.int M.u32) 7))",old)
    def test_refuse_fp_operation_constant(self):
        c="(M.assign 2 (M.operand (M.constant (M.float binary32) 1065353216)))"
        f="(M.assign 4 (M.mul_add M.strict (M.float binary32) (M.copy 1) (M.copy 1) (M.copy 3)))"
        text,stats=candidate([c,self.copy,f],True)
        self.assertEqual(stats["constant_rewrites"],0)
        self.assertIn("(M.mul_add M.strict (M.float binary32) (M.copy 1) (M.copy 1) (M.copy 2))",text)
        self.assertNotIn("(M.mul_add M.strict (M.float binary32) (M.copy 1) (M.copy 1) (M.constant ",text)
    def test_refuse_overwritten_dependency(self):
        # x2 := x1; x1 := 7; x3 := x2; terminal: x3 must still be old x1.
        prior="(M.assign 2 (M.operand (M.copy 1)))"
        overwrite="(M.assign 1 (M.operand (M.constant (M.int M.u32) 7)))"
        text,stats=candidate([prior,overwrite,self.copy,self.binary],True)
        self.assertIn("(M.binary (M.add M.wrapping) (M.int M.u32) (M.constant (M.int M.u32) 7) (M.copy 2))",text)
        self.assertEqual(stats["constant_rewrites"],1)
    def test_division_operand_only_no_arithmetic_evaluation(self):
        d="(M.assign 4 (M.binary (M.div M.strict) (M.int M.u32) (M.copy 1) (M.copy 3)))"
        z=self.c.replace(" 7)"," 0)")
        text,stats=candidate([z,self.copy,d],True)
        self.assertEqual(stats["constant_rewrites"],1)
        self.assertIn("(M.binary (M.div M.strict) (M.int M.u32) (M.copy 1) (M.constant (M.int M.u32) 0))",text)
        # There is no attempt to evaluate div-by-zero, or replace the fault.

if __name__=="__main__":unittest.main()
