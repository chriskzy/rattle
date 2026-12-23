import Std.Tactic

def triangle : Nat → Nat
| 0 => 0
| n+1 => triangle n + n

theorem triangle_double (n : Nat) : 2 * triangle n = n * (n - 1) := by
  induction n with
  | zero => rfl
  | succ n ih =>
    cases n with
    | zero => rfl
    | succ m =>
      simp only [triangle, Nat.succ_sub_one] at ih ⊢
      rw [Nat.mul_add, ih]
      simp only [Nat.succ_mul, Nat.mul_succ]
      omega

theorem triangle_closed (n : Nat) : triangle n = n * (n - 1) / 2 := by
  rw [← triangle_double n]
  omega

-- A reduction over a progression, before truncating to a machine word.
def progression (a d : Nat) : Nat → Nat
| 0 => 0
| n+1 => progression a d n + (a+d*n)

theorem progression_sum (a d n : Nat) : progression a d n = n*a+d*triangle n := by
  induction n with
  | zero => simp [progression, triangle]
  | succ n ih =>
    simp only [progression, triangle, ih, Nat.succ_mul, Nat.mul_add]
    ac_rfl

theorem progression_closed (a d n : Nat) :
    progression a d n = n*a+d*(n*(n-1)/2) := by rw [progression_sum, triangle_closed]

-- Exact unsigned wrapping reduction. No memory effects or FP reassociation.
def wrappingProgression (w : Nat) (a d : BitVec w) : Nat → BitVec w
| 0 => 0
| n+1 => wrappingProgression w a d n + (a+d*BitVec.ofNat w n)

theorem wrapping_progression (w : Nat) (a d n : Nat) :
    wrappingProgression w (BitVec.ofNat w a) (BitVec.ofNat w d) n =
      BitVec.ofNat w (progression a d n) := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [wrappingProgression, progression, ih, BitVec.ofNat_add, BitVec.ofNat_mul]

theorem wrapping_progression_closed (w : Nat) (a d n : Nat) :
    wrappingProgression w (BitVec.ofNat w a) (BitVec.ofNat w d) n =
      BitVec.ofNat w (n*a+d*(n*(n-1)/2)) := by
  rw [wrapping_progression, progression_closed]

-- Exact machine-width bridge for the widened triangular product used in
-- the source candidate. The zero case wraps subtraction but multiplies by zero.
theorem triangle_widened (n : Nat) (h : n < 4294967296) :
    ((BitVec.ofNat 64 n * (BitVec.ofNat 64 n - 1)) / 2).toNat = n*(n-1)/2 := by
  by_cases hz : n = 0
  · subst n; decide
  · have hn : n < 2^64 := by omega
    have hx : n % 2^64 = n := Nat.mod_eq_of_lt hn
    have hs : (2^64 - 1 + n) % 2^64 = n-1 := by omega
    have hp : n*(n-1) < 2^64 := by
      have hb : n*(n-1) ≤ 4294967295*4294967295 := Nat.mul_le_mul (by omega) (by omega)
      omega
    simp only [BitVec.toNat_udiv, BitVec.toNat_mul, BitVec.toNat_sub, BitVec.toNat_ofNat, hx]
    change (n * ((2^64-1+n)%2^64)) % 2^64 / 2 = n*(n-1)/2
    rw [hs, Nat.mod_eq_of_lt hp]

-- Compare the exact narrowed source expression with the original loop.
def affineCandidate (a d n : Nat) : BitVec 32 :=
    BitVec.ofNat 32 n * BitVec.ofNat 32 a + BitVec.ofNat 32 d *
      BitVec.ofNat 32 ((((BitVec.ofNat 64 n * (BitVec.ofNat 64 n - 1)) / 2).toNat) % 2^32)

theorem affine_candidate_matches_loop (a d n : Nat) (h : n < 4294967296) :
    affineCandidate a d n = wrappingProgression 32 (BitVec.ofNat 32 a) (BitVec.ofNat 32 d) n := by
  rw [wrapping_progression_closed]
  unfold affineCandidate
  rw [triangle_widened n h]
  simp only [BitVec.ofNat_add, BitVec.ofNat_mul]
  congr 2
  apply BitVec.eq_of_toNat_eq
  simp [BitVec.toNat_ofNat]

-- Alternative triangle identity splits even/odd factors, enabling a
-- 32-bit-only multiply instead of a widened 64-bit product.
theorem triangle_split (n : Nat) : n*(n-1)/2 = (n/2)*(n-1+n%2) := by
  by_cases h : n%2 = 0
  · have hn : n = 2*(n/2) := by omega
    have product : n*(n-1) = 2*((n/2)*(n-1)) := by
      -- Keep the original second factor: only the first occurrence changes.
      simpa [Nat.mul_assoc] using congrArg (fun x => x*(n-1)) hn
    rw [product, h, Nat.add_zero]
    omega
  · have hr : n%2 = 1 := by omega
    have hn : n-1 = 2*(n/2) := by omega
    have hp : n*(n-1) = 2*((n/2)*n) := by
      calc
        n*(n-1) = n*(2*(n/2)) := by rw [← hn]
        _ = 2*((n/2)*n) := by ac_rfl
    have hn' : n-1+1=n := by omega
    rw [hp, hr, hn']
    omega

def affineSplit (a d n : Nat) : BitVec 32 :=
    let x := BitVec.ofNat 32 n
    x * BitVec.ofNat 32 a + BitVec.ofNat 32 d * ((x/2)*(x-1+x%2))

theorem affine_split_matches_loop (a d n : Nat) (h : n < 4294967296) :
    affineSplit a d n = wrappingProgression 32 (BitVec.ofNat 32 a) (BitVec.ofNat 32 d) n := by
  rw [wrapping_progression_closed, triangle_split]
  by_cases hz : n=0
  · subst n; simp [affineSplit]
  · have hn : n < 2^32 := by omega
    have hn' : n % 2^32 = n := Nat.mod_eq_of_lt hn
    have divEq : BitVec.ofNat 32 n / 2 = BitVec.ofNat 32 (n/2) := by
      apply BitVec.eq_of_toNat_eq
      simp only [BitVec.toNat_udiv, BitVec.toNat_ofNat, hn']
      change n/2 = n/2 % 2^32
      omega
    have subEq : BitVec.ofNat 32 n - 1 = BitVec.ofNat 32 (n-1) := by
      apply BitVec.eq_of_toNat_eq
      simp only [BitVec.toNat_sub, BitVec.toNat_ofNat, hn']
      change (2^32-1+n)%2^32 = (n-1)%2^32
      omega
    have remEq : BitVec.ofNat 32 n % 2 = BitVec.ofNat 32 (n%2) := by
      apply BitVec.eq_of_toNat_eq
      simp [BitVec.toNat_ofNat, hn'] <;> omega
    simp only [affineSplit, divEq, subEq, remEq, BitVec.ofNat_add, BitVec.ofNat_mul]
