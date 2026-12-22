# SPDX-License-Identifier: LicenseRef-MITNC-1.0
import unittest
import discover_generic as dg
from discover_generic import discover

TYPES=["M.non_null","M.float binary32","M.float binary32","M.int M.u8"]
LOAD="(M.assign 2 (M.load (M.deref (M.copy 0) (M.float binary32))))"
STORE="(M.store (M.deref (M.copy 0) (M.float binary32)) (M.copy 1))"
ESCAPE="(M.assign 2 (M.operand (M.copy 0)))"

def seq(*stmts):
    result="M.skip"
    for st in reversed(stmts):result=f"(M.seq {st} {result})"
    return result

def scope(*stmts):return f"(M.with_storage 0 (M.float binary32) {seq(*stmts)})"

class Discovery(unittest.TestCase):
    def test_direct_nonescaping(self):
        selected,_,_,reads,writes=discover(seq(scope(STORE,LOAD)),TYPES)
        self.assertEqual(selected,[0]);self.assertEqual(reads[0],1);self.assertEqual(writes[0],1)
    def test_escaped_pointer(self):
        selected,_,reason,*_=discover(seq(scope(STORE,LOAD,ESCAPE)),TYPES)
        self.assertEqual(selected,[]);self.assertIn("escape, wrong-type or out-of-scope access",reason["0"])
    def test_out_of_scope(self):
        selected,_,reason,*_=discover(seq(scope(STORE,LOAD),LOAD),TYPES)
        self.assertEqual(selected,[]);self.assertIn("escape, wrong-type or out-of-scope access",reason["0"])
    def test_multiple_binding_refused(self):
        selected,_,reason,*_=discover(seq(scope(STORE,LOAD),scope(STORE,LOAD)),TYPES)
        self.assertEqual(selected,[]);self.assertIn("multiple bindings",reason["0"])
    def test_pointer_overwrite(self):
        selected,_,reason,*_=discover(seq(scope(STORE,LOAD,"(M.assign 0 (M.operand (M.copy 1)))")),TYPES)
        self.assertEqual(selected,[]);self.assertIn("pointer overwritten",reason["0"])
    def test_no_candidate(self):
        self.assertEqual(discover(seq("(M.assign 3 (M.operand (M.constant (M.int M.u8) 37)))"),TYPES)[0],[])
    def test_unsupported_control(self):
        with self.assertRaises(ValueError):discover(seq("(M.switch M.skip M.skip)"),TYPES)

class IntegerDiscovery(unittest.TestCase):
    def setUp(self):
        self.inttypes=[t.replace("M.float binary32","M.int M.u32") for t in TYPES]
        self.iload=LOAD.replace("M.float binary32","M.int M.u32")
        self.istore=STORE.replace("M.float binary32","M.int M.u32")
        dg.ALL_SCALARS=True
    def tearDown(self):dg.ALL_SCALARS=False
    def scoped(self,*stmts):return f"(M.with_storage 0 (M.int M.u32) {seq(*stmts)})"
    def test_exact_integer_nonescaping(self):
        selected,_,_,reads,writes=discover(seq(self.scoped(self.istore,self.iload)),self.inttypes)
        self.assertEqual(selected,[0]);self.assertEqual(reads[0],1);self.assertEqual(writes[0],1)
    def test_integer_default_unchanged(self):
        dg.ALL_SCALARS=False
        self.assertEqual(discover(seq(self.scoped(self.istore,self.iload)),self.inttypes)[0],[])
    def test_integer_escape(self):
        self.assertEqual(discover(seq(self.scoped(self.istore,self.iload,ESCAPE)),self.inttypes)[0],[])
    def test_integer_wrong_type(self):
        self.assertEqual(discover(seq(self.scoped(self.istore,self.iload,LOAD)),self.inttypes)[0],[])
    def test_integer_out_of_scope(self):
        self.assertEqual(discover(seq(self.scoped(self.istore,self.iload),self.iload),self.inttypes)[0],[])
if __name__=="__main__":unittest.main()
