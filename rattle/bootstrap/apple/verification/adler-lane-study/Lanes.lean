-- SPDX-License-Identifier: LicenseRef-MITNC-1.0
import Std.Tactic

def sumN : Nat → (Nat → Nat) → Nat
 | 0, _ => 0
 | n+1, f => sumN n f + f n

def weighted (w : Nat) (f : Nat → Nat) : Nat :=
 sumN w (fun i => (w-i)*f i)

theorem sumN_add (n : Nat) (f g : Nat → Nat) :
 sumN n (fun i => f i+g i) = sumN n f + sumN n g := by
 induction n with
 | zero => rfl
 | succ n ih =>
   simp only [sumN,ih]
   omega

theorem sumN_zero (n : Nat) : sumN n (fun _ => 0) = 0 := by
 induction n with
 | zero => rfl
 | succ n ih => simp [sumN,ih]

theorem weighted_add (w : Nat) (f g : Nat → Nat) :
 weighted w (fun i => f i+g i) = weighted w f + weighted w g := by
 unfold weighted
 simp only [Nat.mul_add]
 exact sumN_add w _ _

theorem weighted_zero (w : Nat) : weighted w (fun _ => 0) = 0 := by
 unfold weighted
 simp only [Nat.mul_zero]
 exact sumN_zero w

def oneStep (p : Nat × Nat) (x : Nat) := (p.1+x,p.2+p.1+x)

def runRow : Nat → (Nat → Nat) → (Nat × Nat) → Nat × Nat
 | 0,_,p => p
 | n+1,f,p => oneStep (runRow n f p) (f n)

theorem sumN_congr (n : Nat) (f g : Nat → Nat)
    (h : ∀ i, i<n → f i=g i) : sumN n f = sumN n g := by
 induction n with
 | zero => rfl
 | succ n ih =>
   simp only [sumN, ih (fun i hi => h i (by omega)), h n (by omega)]

theorem weighted_succ (w : Nat) (f : Nat → Nat) :
 weighted (w+1) f = weighted w f + sumN (w+1) f := by
 unfold weighted
 have h : sumN w (fun i => (w+1-i)*f i) =
   sumN w (fun i => (w-i)*f i + f i) := by
   apply sumN_congr; intro i hi
   have k : w+1-i = (w-i)+1 := by omega
   simp [k,Nat.add_mul]
 rw [sumN_add] at h
 simp only [sumN] at *
 rw [h]
 simp
 omega

theorem row_exact (w : Nat) (f : Nat → Nat) (p : Nat × Nat) :
 runRow w f p = (p.1 + sumN w f, p.2 + w*p.1 + weighted w f) := by
 induction w with
 | zero => simp [runRow,sumN,weighted]
 | succ w ih =>
   simp only [runRow,ih,oneStep,sumN,weighted_succ,Nat.succ_mul]
   apply Prod.ext <;> omega

structure Delay where
 groups : Nat
 sums : Nat → Nat
 priors : Nat → Nat

def initDelay : Delay := ⟨0, fun _ => 0, fun _ => 0⟩
def advanceDelay (d : Delay) (f : Nat → Nat) : Delay :=
 ⟨d.groups+1, (fun i => d.sums i+f i), (fun i => d.priors i+d.sums i)⟩
def reconstruct (w a b : Nat) (d : Delay) :=
 (a+sumN w d.sums, b+w*d.groups*a+w*sumN w d.priors+weighted w d.sums)

theorem delay_init (w a b : Nat) : reconstruct w a b initDelay = (a,b) := by
 simp [reconstruct,initDelay,sumN_zero,weighted_zero]

theorem delay_step (w a b : Nat) (d : Delay) (f : Nat → Nat) :
 runRow w f (reconstruct w a b d) = reconstruct w a b (advanceDelay d f) := by
 rw [row_exact]
 simp only [reconstruct,advanceDelay,sumN_add,weighted_add,Nat.mul_add,Nat.mul_succ,Nat.add_mul]
 apply Prod.ext <;> omega

theorem all_rows (w a b : Nat) (rows : List (Nat → Nat)) (d : Delay) :
 rows.foldl (fun p f => runRow w f p) (reconstruct w a b d) =
 reconstruct w a b (rows.foldl advanceDelay d) := by
 induction rows generalizing d with
 | nil => rfl
 | cons f rest ih =>
   simp [List.foldl_cons,delay_step,ih]

theorem delayed_equivalence (w a b : Nat) (rows : List (Nat → Nat)) :
 rows.foldl (fun p f => runRow w f p) (a,b) =
 reconstruct w a b (rows.foldl advanceDelay initDelay) := by
 simpa [delay_init] using all_rows w a b rows initDelay

abbrev modulus : Nat := 2^32
def reduceDelay (d : Delay) : Delay :=
 ⟨d.groups,fun i => d.sums i % modulus,fun i => d.priors i % modulus⟩
def stepDelay32 (d : Delay) (f : Nat → Nat) : Delay :=
 reduceDelay (advanceDelay d f)
def residue (p : Nat × Nat) := (p.1%modulus,p.2%modulus)

theorem sumN_mod (w : Nat) (f : Nat → Nat) :
 sumN w (fun i => f i % modulus) % modulus = sumN w f % modulus := by
 induction w with
 | zero => rfl
 | succ w ih =>
   simp only [sumN]
   rw [Nat.add_mod, Nat.mod_mod,ih,← Nat.add_mod]

theorem weighted_mod (w : Nat) (f : Nat → Nat) :
 weighted w (fun i => f i % modulus) % modulus = weighted w f % modulus := by
 unfold weighted
 have h : sumN w (fun i => (w-i)*(f i%modulus)) % modulus =
          sumN w (fun i => ((w-i)*(f i%modulus))%modulus) % modulus :=
    (sumN_mod w (fun i => (w-i)*(f i%modulus))).symm
 rw [h]
 have h2 : sumN w (fun i => ((w-i)*(f i%modulus))%modulus) =
           sumN w (fun i => ((w-i)*f i)%modulus) := by
  apply sumN_congr
  intro i _
  rw [Nat.mul_mod, Nat.mod_mod, ←Nat.mul_mod]
 rw [h2,sumN_mod]

theorem delay32_commute (d : Delay) (f : Nat → Nat) :
 stepDelay32 (reduceDelay d) f = reduceDelay (advanceDelay d f) := by
 cases d with
 | mk g s t =>
  simp only [stepDelay32,reduceDelay,advanceDelay]
  congr
  · funext i
    exact Nat.mod_add_mod (s i) modulus (f i)
  · funext i
    rw [←Nat.add_mod]

theorem reduce_reconstruct (w a b : Nat) (d : Delay) :
 residue (reconstruct w a b (reduceDelay d)) = residue (reconstruct w a b d) := by
 unfold residue reconstruct
 simp only [reduceDelay]
 apply Prod.ext
 · change (a+sumN w (fun i => d.sums i%modulus))%modulus = (a+sumN w d.sums)%modulus
   rw [Nat.add_mod,sumN_mod,←Nat.add_mod]
 · change (b+w*d.groups*a+w*sumN w (fun i => d.priors i%modulus)+weighted w (fun i => d.sums i%modulus))%modulus = (b+w*d.groups*a+w*sumN w d.priors+weighted w d.sums)%modulus
   have h : w*sumN w (fun i => d.priors i%modulus)%modulus =
            w*sumN w d.priors%modulus := by
     rw [Nat.mul_mod,sumN_mod,←Nat.mul_mod]
   have h2 : (b+w*d.groups*a+w*sumN w (fun i => d.priors i%modulus))%modulus = (b+w*d.groups*a+w*sumN w d.priors)%modulus := by
     rw [Nat.add_mod,h,←Nat.add_mod]
   rw [Nat.add_mod,weighted_mod,h2,←Nat.add_mod]

theorem all_rows32 (rows : List (Nat → Nat)) (d : Delay) :
 rows.foldl stepDelay32 (reduceDelay d) = reduceDelay (rows.foldl advanceDelay d) := by
 induction rows generalizing d with
 | nil => rfl
 | cons f rest ih =>
   simp only [List.foldl_cons,delay32_commute]
   exact ih (advanceDelay d f)

theorem delayed32_equivalence (w a b : Nat) (rows : List (Nat → Nat)) :
 residue (rows.foldl (fun p f => runRow w f p) (a,b)) =
 residue (reconstruct w a b (rows.foldl stepDelay32 initDelay)) := by
 have hinit : reduceDelay initDelay = initDelay := rfl
 rw [←hinit,all_rows32,reduce_reconstruct,delayed_equivalence]

structure Affine where
 m : Nat
 c : Nat
 deriving DecidableEq

def applyAffine (q : Affine) (s : Nat) := (q.m*s+q.c)%modulus

def composeAffine (a b : Affine) : Affine :=
 ⟨(a.m*b.m)%modulus,(a.m*b.c+a.c)%modulus⟩

theorem mul_mod_rhs (a b : Nat) : a*(b%modulus)%modulus = a*b%modulus := by
 rw [Nat.mul_mod a (b%modulus),Nat.mod_mod,←Nat.mul_mod a b]

theorem apply_compose (a b : Affine) (s : Nat) :
 applyAffine (composeAffine a b) s = applyAffine a (applyAffine b s) := by
 unfold applyAffine composeAffine
 simp only
 calc
  ((a.m*b.m)%modulus*s+(a.m*b.c+a.c)%modulus)%modulus
       = ((a.m*b.m)*s+(a.m*b.c+a.c))%modulus := by
           rw [Nat.add_mod, Nat.mul_mod, Nat.mod_mod, ←Nat.mul_mod, Nat.mod_mod, ←Nat.add_mod]
  _ = (a.m*(b.m*s+b.c)+a.c)%modulus := by
           simp [Nat.mul_add,Nat.mul_assoc,Nat.add_assoc]
  _ = (a.m*((b.m*s+b.c)%modulus)+a.c)%modulus := by
           have h : a.m*((b.m*s+b.c)%modulus)%modulus = a.m*(b.m*s+b.c)%modulus := by
             exact mul_mod_rhs _ _
           rw [Nat.add_mod,← h,←Nat.add_mod]

def lcg : Affine := ⟨1664525,1013904223⟩
def revLCG : Affine := ⟨4276115653,634785765⟩

def identityAffine : Affine := ⟨1,0⟩

theorem inverse_lcg : composeAffine lcg revLCG = identityAffine := by decide

theorem lcg_inverse : composeAffine revLCG lcg = identityAffine := by decide

theorem forward_inverse (s : Nat) :
 applyAffine lcg (applyAffine revLCG s) = s%modulus := by
 rw [←apply_compose,inverse_lcg]
 simp [applyAffine,identityAffine]

def forward : Nat → Affine
 | 0 => identityAffine
 | n+1 => composeAffine lcg (forward n)
def reverse : Nat → Affine
 | 0 => identityAffine
 | n+1 => composeAffine revLCG (reverse n)

def iterateForward : Nat → Nat → Nat
 | 0,s => s%modulus
 | n+1,s => applyAffine lcg (iterateForward n s)

theorem forward_exact (n s : Nat) : applyAffine (forward n) s = iterateForward n s := by
 induction n with
 | zero => simp [forward,identityAffine,applyAffine,iterateForward]
 | succ n ih => simp [forward,iterateForward,apply_compose,ih]

theorem applyAffine_mod (f : Affine) (s : Nat) :
 applyAffine f (s%modulus) = applyAffine f s := by
 unfold applyAffine
 have h : f.m*(s%modulus)%modulus = f.m*s%modulus := by
   exact mul_mod_rhs _ _
 rw [Nat.add_mod,h,←Nat.add_mod]

theorem iterate_mod (n s : Nat) : iterateForward n (s%modulus) = iterateForward n s := by
 rw [←forward_exact,←forward_exact,applyAffine_mod]

theorem iterate_first (n s : Nat) :
 iterateForward n (applyAffine lcg s) = iterateForward (n+1) s := by
 induction n generalizing s with
 | zero =>
   change applyAffine lcg s % modulus = applyAffine lcg (s%modulus)
   rw [applyAffine_mod]
   simp [applyAffine]
 | succ n ih =>
   change applyAffine lcg (iterateForward n (applyAffine lcg s)) = applyAffine lcg (iterateForward (n+1) s)
   rw [ih]

theorem reverse_lcg_exact (n s : Nat) :
 iterateForward n (applyAffine (reverse n) s) = s%modulus := by
 induction n generalizing s with
 | zero => simp [reverse,identityAffine,applyAffine,iterateForward]
 | succ n ih =>
   rw [reverse,apply_compose,←iterate_first,forward_inverse,iterate_mod,ih]

theorem iterate_append (n k s : Nat) :
 iterateForward n (iterateForward k s) = iterateForward (n+k) s := by
 induction n with
 | zero =>
   rw [Nat.zero_add]
   change iterateForward k s%modulus = iterateForward k s
   rw [←forward_exact]
   simp [applyAffine]
 | succ n ih =>
   rw [Nat.succ_add]
   change applyAffine lcg (iterateForward n (iterateForward k s)) =
          applyAffine lcg (iterateForward (n+k) s)
   rw [ih]

def laneState (w i g s : Nat) :=
 iterateForward (w*g) (applyAffine (reverse (w-i-1)) s)

theorem lane_positive (w i g s : Nat) (hi : i<w) :
 laneState w i (g+1) s = iterateForward (w*g+i+1) s := by
 unfold laneState
 have h : w*(g+1) = (w*g+i+1)+(w-i-1) := by
   rw [Nat.mul_succ]; omega
 rw [h,←iterate_append,reverse_lcg_exact,iterate_mod]

theorem lane_step (w i g s : Nat) :
 applyAffine (forward w) (laneState w i g s) = laneState w i (g+1) s := by
 unfold laneState
 rw [forward_exact,iterate_append,Nat.mul_succ,Nat.add_comm]

theorem last_lane (w g s : Nat) (hw : 0<w) :
 laneState w (w-1) g s = iterateForward (w*g) s := by
 unfold laneState
 have h : w-(w-1)-1=0 := by omega
 rw [h]
 simp [reverse,identityAffine,applyAffine,iterate_mod]
