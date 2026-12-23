-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
import Std.Tactic
def decodeGray (x : BitVec 32) : BitVec 32 :=
  let x := x ^^^ (x >>> 1)
  let x := x ^^^ (x >>> 2)
  let x := x ^^^ (x >>> 4)
  let x := x ^^^ (x >>> 8)
  x ^^^ (x >>> 16)
def encodeGray (x : BitVec 32) : BitVec 32 := x ^^^ (x >>> 1)
def scanGray (x : BitVec 32) : BitVec 32 :=
  x ^^^ (x >>> 1) ^^^ (x >>> 2) ^^^ (x >>> 3) ^^^ (x >>> 4) ^^^
  (x >>> 5) ^^^ (x >>> 6) ^^^ (x >>> 7) ^^^ (x >>> 8) ^^^ (x >>> 9) ^^^
  (x >>> 10) ^^^ (x >>> 11) ^^^ (x >>> 12) ^^^ (x >>> 13) ^^^ (x >>> 14) ^^^
  (x >>> 15) ^^^ (x >>> 16) ^^^ (x >>> 17) ^^^ (x >>> 18) ^^^ (x >>> 19) ^^^
  (x >>> 20) ^^^ (x >>> 21) ^^^ (x >>> 22) ^^^ (x >>> 23) ^^^ (x >>> 24) ^^^
  (x >>> 25) ^^^ (x >>> 26) ^^^ (x >>> 27) ^^^ (x >>> 28) ^^^ (x >>> 29) ^^^
  (x >>> 30) ^^^ (x >>> 31)
theorem gray_matches_scan (x : BitVec 32) : decodeGray x = scanGray x := by
  simp only [decodeGray, scanGray, BitVec.ushiftRight_xor_distrib, ← BitVec.shiftRight_add, Nat.reduceAdd]
  ac_rfl
theorem gray_left_inverse (x : BitVec 32) : decodeGray (encodeGray x) = x := by
  unfold decodeGray encodeGray
  bv_decide (config := { acNf := true })
theorem gray_right_inverse (x : BitVec 32) : encodeGray (decodeGray x) = x := by
  unfold decodeGray encodeGray
  bv_decide (config := { acNf := true })
