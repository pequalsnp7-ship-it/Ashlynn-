import M311_Polynomial_Potential_Bound
import M311_Input_Derived_Population_Capacity

/-!
# M-311: input-polynomial rank and explicit complexity boundary

This module extracts the strongest currently justified complexity result
from the concrete exact-spectrum population controller.

Proved here:
* the existing integer Information-Lagrangian has an explicit polynomial
  upper bound when K is fixed to n + m + 1;
* the number of strict accepted transitions is bounded by that polynomial;
* the deterministic controller's accepted moves are bounded by that polynomial.

Not proved here:
* every non-satisfying fixed point is escapable;
* a fixed point is a SAT or UNSAT decision;
* a bit-operation refinement for sorting, clause evaluation, spectral
  participation, or arithmetic in the executable implementation.

The final boundary is intentional: a polynomial rank bound is not yet a
polynomial-time decision algorithm.
-/

namespace M311
namespace Complexity
namespace InputPolynomialAudit

open M311.CoupledPopulation

def inputPopulationSize (n m : ℕ) : ℕ := n + m + 1

def inputRankBound (n m : ℕ) : ℕ :=
  let K := inputPopulationSize n m
  K * m * (K * K * n * n + K * K * n + 1) +
    K * n * n + K * K * n

theorem informationLagrangian_input_polynomial_bound
    (n m : ℕ) (X : Population n (inputPopulationSize n m))
    (f : M311.Complexity.SAT.CNF n) :
    informationLagrangian X f ≤ inputRankBound n m := by
  simpa [inputRankBound, inputPopulationSize, lagrangianScale] using
    (M311.CoupledPopulation.informationLagrangian_polynomial_bound
      (n := n) (K := inputPopulationSize n m) X f)

theorem accepted_moves_input_polynomial_bound
    (n m : ℕ)
    (Y : ℕ → Population n (inputPopulationSize n m))
    (f : M311.Complexity.SAT.CNF n) (T : ℕ)
    (hmono : ∀ t, t < T →
      informationLagrangian (Y (t + 1)) f ≤
        informationLagrangian (Y t) f) :
    M311.CoupledPopulation.acceptedTransitionCount Y f T ≤
      inputRankBound n m := by
  simpa [inputRankBound, inputPopulationSize, lagrangianScale] using
    (M311.CoupledPopulation.accepted_transition_count_polynomial_bound
      (n := n) (K := inputPopulationSize n m)
      (Y := Y) (T := T) (f := f) hmono)

theorem exact_controller_accepted_moves_input_polynomial_bound
    (n m : ℕ)
    (X : Population n (inputPopulationSize n m))
    (f : M311.Complexity.SAT.CNF n) (T : ℕ) :
    M311.CoupledPopulation.acceptedTransitionCount
      (M311.CoupledPopulation.exactCoupledOrbit X f) f T ≤
        inputRankBound n m := by
  simpa [inputRankBound, inputPopulationSize, lagrangianScale] using
    (M311.CoupledPopulation.exact_controller_accepted_moves_polynomial_bound
      (n := n) (K := inputPopulationSize n m) X f T)

def candidateDomainSize (n m : ℕ) : ℕ :=
  inputPopulationSize n m * n

theorem candidate_domain_size_formula (n m : ℕ) :
    candidateDomainSize n m = (n + m + 1) * n := rfl

theorem population_size_le_input_square (n m : ℕ) :
    inputPopulationSize n m ≤ (n + m + 1) * (n + m + 1) := by
  have h : 1 ≤ n + m + 1 := by omega
  unfold inputPopulationSize
  nlinarith

/-- A bit-cost refinement is an explicit obligation. A future proof must
instantiate it with a concrete cost semantics for the executable update. -/
structure BitCostRefinement where
  stepBitCost : ℕ → ℕ → ℕ
  polynomialBound : ℕ → ℕ → ℕ
  boundProof : ∀ n m, stepBitCost n m ≤ polynomialBound n m

/-- These separate obligations are required for a full polynomial-time
SAT decision theorem. They are not asserted by this module. -/
structure FullPolynomialDecisionObligations where
  escapeOrUnsat : Prop
  totalTransitionBound : Prop
  bitCostRefinement : Prop
  decisionSoundness : Prop
  decisionCompleteness : Prop

end InputPolynomialAudit
end Complexity
end M311
