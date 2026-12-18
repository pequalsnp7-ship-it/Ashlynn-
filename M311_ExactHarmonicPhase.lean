import Mathlib

namespace M311.ExactHarmonicPhase

/-- Repeated exact phase advancement by a fixed rational increment. -/
def phaseIter : Nat → ℚ → ℚ → ℚ
  | 0, phi, _ => phi
  | n + 1, phi, delta => phaseIter n phi delta + delta

/-- The recursive evolution advances by exactly one increment. -/
theorem phaseIter_succ (n : Nat) (phi delta : ℚ) :
    phaseIter (n + 1) phi delta = phaseIter n phi delta + delta := by
  rfl

/-- Exact closed-form N-step phase evolution. -/
theorem phaseIter_exact (n : Nat) (phi delta : ℚ) :
    phaseIter n phi delta = phi + (n : ℚ) * delta := by
  induction n with
  | zero =>
      simp [phaseIter]
  | succ n ih =>
      simp only [phaseIter]
      rw [ih]
      push_cast
      ring

/-- Step-composition invariance for any two natural-number horizons. -/
theorem phaseIter_add (n k : Nat) (phi delta : ℚ) :
    phaseIter (n + k) phi delta =
      phaseIter n phi delta + (k : ℚ) * delta := by
  rw [phaseIter_exact, phaseIter_exact]
  push_cast
  ring

end M311.ExactHarmonicPhase
