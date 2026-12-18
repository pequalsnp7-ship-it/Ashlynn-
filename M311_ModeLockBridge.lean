import Mathlib
import M311_ExactHarmonicPhase

namespace M311.ModeLockBridge

open M311.ExactHarmonicPhase

/-- At step k, the phase increment is exactly the selected locked increment. -/
def LockedIncrementAt (phi : Nat → ℚ) (delta : ℚ) (k : Nat) : Prop :=
  phi (k + 1) = phi k + delta

/-- A trajectory locked at every step before n has the exact N-step phase. -/
theorem trajectory_eq_phaseIter_of_locked
    (phi : Nat → ℚ) (delta : ℚ) :
    ∀ n : Nat,
      (∀ k : Nat, k < n → LockedIncrementAt phi delta k) →
      phi n = phaseIter n (phi 0) delta := by
  intro n hLock
  induction n with
  | zero =>
      simp [phaseIter]
  | succ n ih =>
      have hPrev :
          phi n = phaseIter n (phi 0) delta := by
        apply ih
        intro k hk
        exact hLock k (Nat.lt_succ_of_lt hk)
      have hStep : phi (n + 1) = phi n + delta := by
        exact hLock n (Nat.lt_succ_self n)
      rw [hStep, hPrev]
      simp [phaseIter]

/-- The same locked trajectory has the rational closed form. -/
theorem trajectory_exact_of_locked
    (phi : Nat → ℚ) (delta : ℚ) (n : Nat)
    (hLock : ∀ k : Nat, k < n → LockedIncrementAt phi delta k) :
    phi n = phi 0 + (n : ℚ) * delta := by
  rw [trajectory_eq_phaseIter_of_locked phi delta n hLock]
  exact phaseIter_exact n (phi 0) delta

end M311.ModeLockBridge
