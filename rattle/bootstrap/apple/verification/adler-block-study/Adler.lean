-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
import Std.Tactic
def step (p : Nat × Nat) (x : Nat) : Nat × Nat :=
  (p.1+x,p.2+p.1+x)
def residues (p : Nat × Nat) : Nat × Nat := (p.1%65521,p.2%65521)
def stepMod (p : Nat × Nat) (x : Nat) : Nat × Nat := residues (step p x)
theorem step_commutes (p : Nat × Nat) (x : Nat) :
    residues (step (residues p) x) = residues (step p x) := by
  rcases p with ⟨a,b⟩
  have h : ((b%65521+a%65521)+x)%65521 = (b+a+x)%65521 := by
    rw [← Nat.mod_add_mod (b%65521+a%65521) 65521 x, ← Nat.add_mod, Nat.mod_add_mod]
  simp [residues, step, h]
theorem block_mod_exact (xs : List Nat) (p : Nat × Nat) :
    xs.foldl stepMod (residues p) = residues (xs.foldl step p) := by
  induction xs generalizing p with
  | nil => rfl
  | cons x xs ih =>
    simp only [List.foldl_cons, stepMod, step_commutes]
    exact ih (step p x)

def maxA (n : Nat) : Nat := 65520+255*n
def maxB : Nat → Nat
 | 0 => 65520
 | n+1 => maxB n + maxA (n+1)

theorem step_bound {n a b x : Nat} (ha : a ≤ maxA n) (hb : b ≤ maxB n) (hx : x ≤ 255) :
    a+x ≤ maxA (n+1) ∧ b+a+x ≤ maxB (n+1) := by
  simp [maxA, maxB, Nat.mul_succ] at *
  omega

theorem run_bound (xs : List Nat) (n a b : Nat)
    (ha : a ≤ maxA n) (hb : b ≤ maxB n) (hx : ∀ x ∈ xs, x ≤ 255) :
    (xs.foldl step (a,b)).1 ≤ maxA (n+xs.length) ∧
    (xs.foldl step (a,b)).2 ≤ maxB (n+xs.length) := by
  induction xs generalizing n a b with
  | nil => simpa using And.intro ha hb
  | cons x xs ih =>
    have h := step_bound ha hb (hx x (by simp))
    have hrest : ∀ y ∈ xs, y ≤ 255 := by
      intro y hy; exact hx y (by simp [hy])
    simpa [List.foldl_cons, step, Nat.add_assoc, Nat.add_comm, Nat.add_left_comm] using
      ih (n+1) (a+x) (b+a+x) h.1 h.2 hrest

theorem maxA_mono {m n : Nat} (h : m ≤ n) : maxA m ≤ maxA n := by
  unfold maxA
  omega
theorem maxB_mono {m n : Nat} (h : m ≤ n) : maxB m ≤ maxB n := by
  induction n with
  | zero =>
    have hm : m=0 := by omega
    rw [hm]; exact Nat.le_refl _
  | succ n ih =>
    by_cases hm : m≤n
    · exact Nat.le_trans (ih hm) (Nat.le_add_right ..)
    · have hm : m=n+1 := by omega
      rw [hm]; exact Nat.le_refl _

theorem maxB_closed (n : Nat) : 2*maxB n = 131040*(n+1)+255*n*(n+1) := by
  induction n with
  | zero => decide
  | succ n ih =>
    rw [maxB, Nat.mul_add, ih, maxA]
    simp only [Nat.mul_add, Nat.add_mul, Nat.mul_one]
    omega
theorem cap_safe : maxB 5552 = 4294690200 := by
  have h := maxB_closed 5552
  omega
theorem cap_next_unsafe : maxB 5553 = 4296171735 := by
  have h := maxB_closed 5553
  omega
theorem all_block_sums_fit (xs : List Nat) (a b : Nat)
    (ha : a < 65521) (hb : b < 65521) (hx : ∀ x ∈ xs, x ≤ 255)
    (hn : xs.length ≤ 5552) :
    (xs.foldl step (a,b)).1 < 2^32 ∧ (xs.foldl step (a,b)).2 < 2^32 := by
  have h := run_bound xs 0 a b (by simp [maxA]; omega) (by simp [maxB]; omega) hx
  simp only [Nat.zero_add] at h
  have hA := maxA_mono hn
  have hB := maxB_mono hn
  rw [cap_safe] at hB
  have hAmax : maxA 5552 < 2^32 := by decide
  omega

-- Four-byte group contraction, used by third optimized implementation.
def step4 (p : Nat × Nat) (w x y z : Nat) : Nat × Nat :=
  (p.1+w+x+y+z, p.2+4*p.1+4*w+3*x+2*y+z)
theorem step4_exact (p : Nat × Nat) (w x y z : Nat) :
    [w,x,y,z].foldl step p = step4 p w x y z := by
  rcases p with ⟨a,b⟩
  simp [List.foldl_cons, step, step4]
  omega
