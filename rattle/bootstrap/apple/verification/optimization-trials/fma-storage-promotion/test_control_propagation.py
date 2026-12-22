# SPDX-License-Identifier: LicenseRef-MITNC-1.0
"""Structural discovery tests; exact emitted proof remains mandatory."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

HERE=Path(__file__).resolve().parent
def seq(*items):
    result="M.skip"
    for item in reversed(items):result=f"(M.seq {item} {result})"
    return result

def literal(x,v):
    return f"(M.assign {x} (M.operand (M.constant (M.int M.u32) {v})))"

def add(dst,x):
    return f"(M.assign {dst} (M.binary (M.add M.wrapping) (M.int M.u32) (M.copy {x}) (M.copy 1)))"

def candidate(*stmts):
    with tempfile.TemporaryDirectory() as tmp:
        work=Path(tmp);(work/"src").mkdir()
        (work/"src/Joined.antt").write_text(f"joined ctx = record (promoted ctx) {{body = {seq(*stmts)}}}\nabbrev pub dead\n")
        subprocess.run([sys.executable,str(HERE/"discover_control_propagation_generic.py"),tmp],check=True,capture_output=True)
        body=(work/"src/Propagated.antt").read_text().split("propagated ctx = ",1)[1].split("\npub body_proof",1)[0]
        stats=json.loads((work/"propagation-receipt.json").read_text())
        return body,stats

class ControlPropagation(unittest.TestCase):
    def test_block_exit_fact(self):
        block=f"(M.block {seq(literal(2,7),'(M.exit 0)')})"
        body,stats=candidate(block,add(3,2),"(M.return (M.copy 3))")
        self.assertEqual(stats["constant_rewrites"],1)
        self.assertIn("(M.constant (M.int M.u32) 7) (M.copy 1)",body)
    def test_outer_exit_fact(self):
        child=f"(M.block {seq(literal(2,7),'(M.exit 1)')})"
        block=f"(M.block {seq(child,literal(2,42))})"
        body,stats=candidate(block,add(3,2),"(M.return (M.copy 3))")
        self.assertEqual(stats["constant_rewrites"],1)
        self.assertNotIn("(M.constant (M.int M.u32) 42)",body)
        self.assertIn("(M.constant (M.int M.u32) 7) (M.copy 1)",body)
    def test_join_requires_agreement(self):
        diverge=f"(M.cond (M.copy 0) {seq(literal(2,7))} {seq(literal(2,8))})"
        body,stats=candidate(diverge,add(3,2),"(M.return (M.copy 3))")
        self.assertEqual(stats["constant_rewrites"],0)
        self.assertIn(add(3,2),body)
    def test_join_same_fact(self):
        agree=f"(M.cond (M.copy 0) {seq(literal(2,7))} {seq(literal(2,7))})"
        body,stats=candidate(agree,add(3,2),"(M.return (M.copy 3))")
        self.assertEqual(stats["constant_rewrites"],1)
        self.assertIn("(M.constant (M.int M.u32) 7) (M.copy 1)",body)
    def test_loop_entry_resets_prior_facts(self):
        loop=f"(M.loop {seq(add(3,2),literal(2,8),'(M.exit 0)')})"
        body,stats=candidate(literal(2,7),loop,add(4,2),"(M.return (M.copy 4))")
        self.assertEqual(stats["constant_rewrites"],0)
        self.assertIn(add(3,2),body)
        self.assertNotIn(add(4,2),body)
    def test_storage_binding_kills_old_fact(self):
        storage=f"(M.with_storage 2 (M.int M.u32) {seq(add(3,2))})"
        # Deliberately synthetic shape only: invalid types won't survive AnTT.
        body,stats=candidate(literal(2,7),storage,"(M.return (M.copy 3))")
        self.assertEqual(stats["constant_rewrites"],0)
        self.assertIn(add(3,2),body)

if __name__=="__main__":unittest.main()
