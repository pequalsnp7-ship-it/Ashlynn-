import Mathlib

/-!
# M-311 exact harmonic phase progression

All phase values and increments are rational. The iteration is a closed
form exact recurrence, so there is no floating-point approximation or
rounding drift. This module proves arithmetic progression only; it does not
assert that a physical or spectral frequency drives a Run-41 transition.
-/

namespace M311
namespace ExactHarmonicPhase

/-- Exact rational phase after n steps with fixed rational increment. -/
def phaseIter (n : ℕ) (phase₀ delta : ℚ) : ℚ :=
  phase₀ + (n : ℚ) * delta

/-- Closed form of exact phase iteration. -/
theorem phaseIter_exact (n : ℕ) (phase₀ delta : ℚ) :
    phaseIter n phase₀ delta = phase₀ + (n : ℚ) * delta := rfl

/-- Iterating n steps and then k steps is identical to n+k steps. -/
theorem phaseIter_add (n k : ℕ) (phase₀ delta : ℚ) :
    phaseIter (n + k) phase₀ delta =
      phaseIter n phase₀ delta + (k : ℚ) * delta := by
  simp [phaseIter]
  push_cast
  ring

/-- One-step recurrence for the exact closed form. -/
theorem phaseIter_succ (n : ℕ) (phase₀ delta : ℚ) :
    phaseIter (n + 1) phase₀ delta =
      phaseIter n phase₀ delta + delta := by
  simp [phaseIter]
  push_cast
  ring

end ExactHarmonicPhase
end M311
