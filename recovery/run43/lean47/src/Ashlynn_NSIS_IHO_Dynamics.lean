import Std
import Std.Tactic

/-!
Exact arithmetic facts for the declared IHO Cayley calibration.
The continuous real-valued Hamiltonian identities are stated and derived in
IHO_MATHEMATICS.md; this Lean file certifies the rational calibration constants.
-/
namespace AshlynnNSIS.IHODynamics

/-- Cayley parameter a = h*omega/2 selected by lambda_- = 1787/2000. -/
def cayleyParameterNumerator : Nat := 213
def cayleyParameterDenominator : Nat := 3787

/-- Stable eigenvalue (1-a)/(1+a), represented as an unreduced ratio. -/
def stableMultiplierNumerator : Nat :=
  cayleyParameterDenominator - cayleyParameterNumerator
def stableMultiplierDenominator : Nat :=
  cayleyParameterDenominator + cayleyParameterNumerator

/-- Unstable eigenvalue (1+a)/(1-a), represented as an unreduced ratio. -/
def unstableMultiplierNumerator : Nat := stableMultiplierDenominator
def unstableMultiplierDenominator : Nat := stableMultiplierNumerator

theorem stable_multiplier_is_1787_over_2000 :
    stableMultiplierNumerator * 2000 = 1787 * stableMultiplierDenominator := by
  decide

theorem unstable_multiplier_is_2000_over_1787 :
    unstableMultiplierNumerator * 1787 = 2000 * unstableMultiplierDenominator := by
  decide

theorem stable_unstable_product_is_one :
    stableMultiplierNumerator * unstableMultiplierNumerator =
      stableMultiplierDenominator * unstableMultiplierDenominator := by
  decide

theorem cayley_step_times_omega :
    2 * cayleyParameterNumerator = 426 := by
  decide

theorem cayley_parameter_denominator :
    cayleyParameterDenominator = 3787 := by
  rfl

end AshlynnNSIS.IHODynamics
