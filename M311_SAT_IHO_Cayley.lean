import Mathlib

/-!
# Ashlynn M-311: exact rational inverted-harmonic-oscillator step

This ports the recovered Run-43 Cayley calibration into the current Lean
4.19 project without importing the old Lean-4.7 source tree.

The scalar IHO phase update is concrete and exact. Its frequency and time-step
remain explicit positive rational parameters satisfying the recovered
calibration. This module does not pretend to derive the CNF-coupled
Information-Lagrangian or Channel-37 coordinate.
-/

namespace M311
namespace Complexity
namespace Rotor

/-- Recovered Cayley parameter: a = h*omega/2 = 213/3787. -/
def cayleyA : ℚ := 213 / 3787

/-- Recovered dimensionless step-frequency product h*omega = 426/3787. -/
def calibratedStepOmega : ℚ := 426 / 3787

theorem cayley_parameter_exact :
    2 * cayleyA = calibratedStepOmega := by
  norm_num [cayleyA, calibratedStepOmega]

theorem cayley_parameter_between_zero_one :
    0 < cayleyA ∧ cayleyA < 1 := by
  norm_num [cayleyA]

theorem cayley_denominator_nonzero :
    (1 : ℚ) - cayleyA ^ 2 ≠ 0 := by
  norm_num [cayleyA]

/-- Exact stable Cayley multiplier, calibrated to H_topo = 1787/2000. -/
def stableModeMultiplier : ℚ := (1 - cayleyA) / (1 + cayleyA)

/-- Exact reciprocal unstable multiplier. -/
def unstableModeMultiplier : ℚ := (1 + cayleyA) / (1 - cayleyA)

theorem stable_mode_is_1787_over_2000 :
    stableModeMultiplier = 1787 / 2000 := by
  norm_num [stableModeMultiplier, cayleyA]

theorem unstable_mode_is_2000_over_1787 :
    unstableModeMultiplier = 2000 / 1787 := by
  norm_num [unstableModeMultiplier, cayleyA]

theorem stable_unstable_modes_reciprocal :
    stableModeMultiplier * unstableModeMultiplier = 1 := by
  norm_num [stableModeMultiplier, unstableModeMultiplier, cayleyA]

/-- Physical/model frequency and step are exact rational inputs. -/
structure IHOFrequency where
  omega : ℚ
  step : ℚ
  omegaPositive : 0 < omega
  stepPositive : 0 < step
  calibrated : step * omega = calibratedStepOmega

/-- Phase-space point for qdot=p and pdot=omega^2*q. -/
structure IHOPhaseState where
  q : ℚ
  p : ℚ
  deriving Repr, DecidableEq

@[ext] theorem IHOPhaseState.ext (x y : IHOPhaseState)
    (hq : x.q = y.q) (hp : x.p = y.p) : x = y := by
  cases x
  cases y
  simp_all

/-- Continuous inverted-harmonic-oscillator vector field. -/
def ihoVectorField (f : IHOFrequency) (z : IHOPhaseState) : ℚ × ℚ :=
  (z.p, f.omega ^ 2 * z.q)

theorem ihoVectorField_stable_eigenvector (f : IHOFrequency) :
    ihoVectorField f ⟨1, -f.omega⟩ =
      (-f.omega, (-f.omega) * (-f.omega)) := by
  simp [ihoVectorField]
  <;> ring_nf

theorem ihoVectorField_unstable_eigenvector (f : IHOFrequency) :
    ihoVectorField f ⟨1, f.omega⟩ =
      (f.omega, f.omega * f.omega) := by
  simp [ihoVectorField]
  <;> ring_nf

/-- Exact rational Cayley step; no floating-point eigensolver is involved. -/
def ihoCayleyStep (f : IHOFrequency) (z : IHOPhaseState) : IHOPhaseState :=
  let a := cayleyA
  let den := 1 - a ^ 2
  { q := ((1 + a ^ 2) * z.q + f.step * z.p) / den
    p := (f.step * f.omega ^ 2 * z.q + (1 + a ^ 2) * z.p) / den }

theorem frequency_step_calibration (f : IHOFrequency) :
    f.step * f.omega = 2 * cayleyA := by
  rw [f.calibrated, ← cayley_parameter_exact]

/-- Stable eigenmode: exact q-coordinate multiplier. -/
theorem ihoCayleyStep_stable_mode_q (f : IHOFrequency) :
    (ihoCayleyStep f ⟨1, -f.omega⟩).q = stableModeMultiplier := by
  simp [ihoCayleyStep]
  rw [show f.step * f.omega ^ 2 = (2 * cayleyA) * f.omega by
    calc
      f.step * f.omega ^ 2 = (f.step * f.omega) * f.omega := by ring
      _ = (2 * cayleyA) * f.omega := by rw [frequency_step_calibration]]
  field_simp [cayley_denominator_nonzero,
    show (1 : ℚ) + cayleyA ≠ 0 by norm_num [cayleyA],
    show (1 : ℚ) - cayleyA ≠ 0 by norm_num [cayleyA]]
  unfold stableModeMultiplier
  <;> ring_nf

/-- Stable eigenmode: exact p-coordinate multiplier. -/
theorem ihoCayleyStep_stable_mode_p (f : IHOFrequency) :
    (ihoCayleyStep f ⟨1, -f.omega⟩).p =
      -stableModeMultiplier * f.omega := by
  simp [ihoCayleyStep]
  rw [show f.step * f.omega = 2 * cayleyA by
    exact frequency_step_calibration f]
  field_simp [cayley_denominator_nonzero,
    show (1 : ℚ) + cayleyA ≠ 0 by norm_num [cayleyA],
    show (1 : ℚ) - cayleyA ≠ 0 by norm_num [cayleyA]]
  unfold stableModeMultiplier
  <;> ring_nf

/-- Unstable eigenmode: exact q-coordinate multiplier. -/
theorem ihoCayleyStep_unstable_mode_q (f : IHOFrequency) :
    (ihoCayleyStep f ⟨1, f.omega⟩).q = unstableModeMultiplier := by
  simp [ihoCayleyStep]
  rw [show f.step * f.omega ^ 2 = (2 * cayleyA) * f.omega by
    calc
      f.step * f.omega ^ 2 = (f.step * f.omega) * f.omega := by ring
      _ = (2 * cayleyA) * f.omega := by rw [frequency_step_calibration]]
  field_simp [cayley_denominator_nonzero,
    show (1 : ℚ) - cayleyA ≠ 0 by norm_num [cayleyA],
    show (1 : ℚ) + cayleyA ≠ 0 by norm_num [cayleyA]]
  unfold unstableModeMultiplier
  <;> ring_nf

/-- Unstable eigenmode: exact p-coordinate multiplier. -/
theorem ihoCayleyStep_unstable_mode_p (f : IHOFrequency) :
    (ihoCayleyStep f ⟨1, f.omega⟩).p =
      unstableModeMultiplier * f.omega := by
  simp [ihoCayleyStep]
  rw [show f.step * f.omega = 2 * cayleyA by
    exact frequency_step_calibration f]
  field_simp [cayley_denominator_nonzero,
    show (1 : ℚ) - cayleyA ≠ 0 by norm_num [cayleyA],
    show (1 : ℚ) + cayleyA ≠ 0 by norm_num [cayleyA]]
  unfold unstableModeMultiplier
  <;> ring_nf

#print axioms cayley_parameter_exact
#print axioms stable_mode_is_1787_over_2000
#print axioms unstable_mode_is_2000_over_1787
#print axioms stable_unstable_modes_reciprocal
#print axioms ihoVectorField_stable_eigenvector
#print axioms ihoVectorField_unstable_eigenvector
#print axioms frequency_step_calibration
#print axioms ihoCayleyStep_stable_mode_q
#print axioms ihoCayleyStep_stable_mode_p
#print axioms ihoCayleyStep_unstable_mode_q
#print axioms ihoCayleyStep_unstable_mode_p

end Rotor
end Complexity
end M311
