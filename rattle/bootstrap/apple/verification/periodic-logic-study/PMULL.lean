-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
import Std.Tactic
-- Carryless multiplication modeled by XOR of shifted partial products.
def clmul64 (x y : BitVec 64) : BitVec 128 :=
  (if y.getLsbD 0 then (x.zeroExtend 128) <<< 0 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 1 then (x.zeroExtend 128) <<< 1 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 2 then (x.zeroExtend 128) <<< 2 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 3 then (x.zeroExtend 128) <<< 3 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 4 then (x.zeroExtend 128) <<< 4 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 5 then (x.zeroExtend 128) <<< 5 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 6 then (x.zeroExtend 128) <<< 6 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 7 then (x.zeroExtend 128) <<< 7 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 8 then (x.zeroExtend 128) <<< 8 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 9 then (x.zeroExtend 128) <<< 9 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 10 then (x.zeroExtend 128) <<< 10 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 11 then (x.zeroExtend 128) <<< 11 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 12 then (x.zeroExtend 128) <<< 12 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 13 then (x.zeroExtend 128) <<< 13 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 14 then (x.zeroExtend 128) <<< 14 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 15 then (x.zeroExtend 128) <<< 15 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 16 then (x.zeroExtend 128) <<< 16 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 17 then (x.zeroExtend 128) <<< 17 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 18 then (x.zeroExtend 128) <<< 18 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 19 then (x.zeroExtend 128) <<< 19 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 20 then (x.zeroExtend 128) <<< 20 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 21 then (x.zeroExtend 128) <<< 21 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 22 then (x.zeroExtend 128) <<< 22 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 23 then (x.zeroExtend 128) <<< 23 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 24 then (x.zeroExtend 128) <<< 24 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 25 then (x.zeroExtend 128) <<< 25 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 26 then (x.zeroExtend 128) <<< 26 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 27 then (x.zeroExtend 128) <<< 27 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 28 then (x.zeroExtend 128) <<< 28 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 29 then (x.zeroExtend 128) <<< 29 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 30 then (x.zeroExtend 128) <<< 30 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 31 then (x.zeroExtend 128) <<< 31 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 32 then (x.zeroExtend 128) <<< 32 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 33 then (x.zeroExtend 128) <<< 33 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 34 then (x.zeroExtend 128) <<< 34 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 35 then (x.zeroExtend 128) <<< 35 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 36 then (x.zeroExtend 128) <<< 36 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 37 then (x.zeroExtend 128) <<< 37 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 38 then (x.zeroExtend 128) <<< 38 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 39 then (x.zeroExtend 128) <<< 39 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 40 then (x.zeroExtend 128) <<< 40 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 41 then (x.zeroExtend 128) <<< 41 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 42 then (x.zeroExtend 128) <<< 42 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 43 then (x.zeroExtend 128) <<< 43 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 44 then (x.zeroExtend 128) <<< 44 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 45 then (x.zeroExtend 128) <<< 45 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 46 then (x.zeroExtend 128) <<< 46 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 47 then (x.zeroExtend 128) <<< 47 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 48 then (x.zeroExtend 128) <<< 48 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 49 then (x.zeroExtend 128) <<< 49 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 50 then (x.zeroExtend 128) <<< 50 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 51 then (x.zeroExtend 128) <<< 51 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 52 then (x.zeroExtend 128) <<< 52 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 53 then (x.zeroExtend 128) <<< 53 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 54 then (x.zeroExtend 128) <<< 54 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 55 then (x.zeroExtend 128) <<< 55 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 56 then (x.zeroExtend 128) <<< 56 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 57 then (x.zeroExtend 128) <<< 57 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 58 then (x.zeroExtend 128) <<< 58 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 59 then (x.zeroExtend 128) <<< 59 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 60 then (x.zeroExtend 128) <<< 60 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 61 then (x.zeroExtend 128) <<< 61 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 62 then (x.zeroExtend 128) <<< 62 else (0 : BitVec 128)) ^^^
  (if y.getLsbD 63 then (x.zeroExtend 128) <<< 63 else (0 : BitVec 128))
def packed (a b : BitVec 16) : BitVec 64 :=
  a.zeroExtend 64 ||| (b.zeroExtend 64 <<< 32)
def mortonSquare (a b : BitVec 16) : BitVec 32 :=
  let square := clmul64 (packed a b) (packed a b)
  square.extractLsb' 0 32 ||| (square.extractLsb' 64 32 <<< 1)
def mortonOracle (a b : BitVec 16) : BitVec 32 :=
  (if a.getLsbD 0 then (1 : BitVec 32) <<< 0 else 0) |||
  (if b.getLsbD 0 then (1 : BitVec 32) <<< 1 else 0) |||
  (if a.getLsbD 1 then (1 : BitVec 32) <<< 2 else 0) |||
  (if b.getLsbD 1 then (1 : BitVec 32) <<< 3 else 0) |||
  (if a.getLsbD 2 then (1 : BitVec 32) <<< 4 else 0) |||
  (if b.getLsbD 2 then (1 : BitVec 32) <<< 5 else 0) |||
  (if a.getLsbD 3 then (1 : BitVec 32) <<< 6 else 0) |||
  (if b.getLsbD 3 then (1 : BitVec 32) <<< 7 else 0) |||
  (if a.getLsbD 4 then (1 : BitVec 32) <<< 8 else 0) |||
  (if b.getLsbD 4 then (1 : BitVec 32) <<< 9 else 0) |||
  (if a.getLsbD 5 then (1 : BitVec 32) <<< 10 else 0) |||
  (if b.getLsbD 5 then (1 : BitVec 32) <<< 11 else 0) |||
  (if a.getLsbD 6 then (1 : BitVec 32) <<< 12 else 0) |||
  (if b.getLsbD 6 then (1 : BitVec 32) <<< 13 else 0) |||
  (if a.getLsbD 7 then (1 : BitVec 32) <<< 14 else 0) |||
  (if b.getLsbD 7 then (1 : BitVec 32) <<< 15 else 0) |||
  (if a.getLsbD 8 then (1 : BitVec 32) <<< 16 else 0) |||
  (if b.getLsbD 8 then (1 : BitVec 32) <<< 17 else 0) |||
  (if a.getLsbD 9 then (1 : BitVec 32) <<< 18 else 0) |||
  (if b.getLsbD 9 then (1 : BitVec 32) <<< 19 else 0) |||
  (if a.getLsbD 10 then (1 : BitVec 32) <<< 20 else 0) |||
  (if b.getLsbD 10 then (1 : BitVec 32) <<< 21 else 0) |||
  (if a.getLsbD 11 then (1 : BitVec 32) <<< 22 else 0) |||
  (if b.getLsbD 11 then (1 : BitVec 32) <<< 23 else 0) |||
  (if a.getLsbD 12 then (1 : BitVec 32) <<< 24 else 0) |||
  (if b.getLsbD 12 then (1 : BitVec 32) <<< 25 else 0) |||
  (if a.getLsbD 13 then (1 : BitVec 32) <<< 26 else 0) |||
  (if b.getLsbD 13 then (1 : BitVec 32) <<< 27 else 0) |||
  (if a.getLsbD 14 then (1 : BitVec 32) <<< 28 else 0) |||
  (if b.getLsbD 14 then (1 : BitVec 32) <<< 29 else 0) |||
  (if a.getLsbD 15 then (1 : BitVec 32) <<< 30 else 0) |||
  (if b.getLsbD 15 then (1 : BitVec 32) <<< 31 else 0)
set_option maxHeartbeats 250000 in
theorem packed_square_exact (a b : BitVec 16) :
    mortonSquare a b = mortonOracle a b := by
  unfold mortonSquare mortonOracle clmul64 packed
  bv_decide
