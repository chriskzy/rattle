-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
import Std.Tactic

-- A low-word zero extension may be subsumed by another narrow use.
theorem twice_narrow (a : Nat) : (a % 2^32) % 2^32 = a % 2^32 := by omega

theorem narrow_add (a b : Nat) : ((a % 2^32) + (b % 2^32)) % 2^32 = (a+b) % 2^32 := by
  exact (Nat.add_mod a b (2^32)).symm

theorem narrow_mul (a b : Nat) : ((a % 2^32) * (b % 2^32)) % 2^32 = (a*b) % 2^32 := by
  exact (Nat.mul_mod a b (2^32)).symm

theorem narrow_sub (a b : BitVec 64) : ((a.extractLsb' 0 32) - (b.extractLsb' 0 32)) = (a-b).extractLsb' 0 32 := by bv_decide

-- A prior A64 W write zeros the upper X bits. The wide consumer may then
-- read the source without an additional narrowing instruction.
theorem prior_word_write_bound (a : Nat) : a % 2^32 < 2^32 := by omega

theorem wide_forward (a : Nat) (h : a < 2^32) : a % 2^32 = a := by omega

theorem zero_ext_twice (a : Nat) : (a % 2^32) % 2^64 = a % 2^32 := by omega

-- Counterexample if a wide consumer reads an unproved high word.
theorem wide_forward_bad : ((2^32 + 7) % 2^32) * 3 % 2^64 ≠ (2^32 + 7) * 3 % 2^64 := by decide
