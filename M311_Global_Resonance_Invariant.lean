import M311_Coupled_Population_Dynamics

/-!
# Global resonance invariant: coordinated-response audit

This module formalizes the four-coordinate regression that defeats every
fixed move order at most three.  It is an audit of the required global
response object, not yet a universal escape theorem and not a polynomial
algorithm.  The exact full-coordinate response is retained so that later
invariant work cannot silently discard the demonstrated obstruction.
-/

namespace M311
namespace Complexity
namespace SAT
namespace GlobalResonanceAudit

open M311.CoupledPopulation

private def v0 : Fin 4 := ⟨0, by decide⟩
private def v1 : Fin 4 := ⟨1, by decide⟩
private def v2 : Fin 4 := ⟨2, by decide⟩
private def v3 : Fin 4 := ⟨3, by decide⟩

private def pos (i : Fin 4) : Literal 4 := ⟨i, true⟩
private def neg (i : Fin 4) : Literal 4 := ⟨i, false⟩

/-- The exact 21-clause regression formula. -/
def regressionFormula : CNF 4 :=
  [ [pos v0, neg v1, pos v3]
  , [pos v1, neg v2, pos v3]
  , [pos v0, pos v1, pos v2]
  , [pos v0, neg v2, neg v3]
  , [neg v0, neg v1, neg v3]
  , [pos v0, neg v1, neg v3]
  , [neg v1, pos v2, neg v3]
  , [neg v0, neg v1, pos v2]
  , [pos v0, pos v1, pos v3]
  , [pos v0, pos v1, neg v3]
  , [pos v0, neg v1, pos v2]
  , [neg v0, pos v1, pos v3]
  , [pos v0, neg v1, neg v2]
  , [neg v0, pos v1, neg v2]
  , [neg v0, pos v2, pos v3]
  , [pos v0, pos v2, pos v3]
  , [pos v1, neg v2, neg v3]
  , [neg v0, neg v2, neg v3]
  , [neg v0, neg v1, pos v3]
  , [neg v0, neg v1, neg v2]
  , [neg v1, pos v2, pos v3] ]

/-- Initial Boolean state 0110. -/
def initialAssignment : Assignment 4 :=
  fun i => decide (i.val = 1 ∨ i.val = 2)

/-- Satisfying state 1001. -/
def satisfyingAssignment : Assignment 4 :=
  fun i => decide (i.val = 0 ∨ i.val = 3)

/-- A coordinated flip of an arbitrary set of Boolean coordinates. -/
def flipSet (a : Assignment 4) (S : Finset (Fin 4)) : Assignment 4 :=
  fun i => if i ∈ S then !(a i) else a i

/-- The single-member population used for exact Lagrangian evaluation. -/
def initialPopulation : Population 4 1 := fun _ => initialAssignment

/-- Lift a coordinated assignment perturbation to the population. -/
def populationAfter (S : Finset (Fin 4)) : Population 4 1 :=
  fun _ => flipSet initialAssignment S

/-- The full coordinate set is the order-four coordinated resonance. -/
def allCoordinates : Finset (Fin 4) := Finset.univ

theorem regressionFormula_has_21_clauses :
    regressionFormula.length = 21 := by decide

theorem regressionFormula_is_sat : IsSAT regressionFormula := by
  exact ⟨satisfyingAssignment, by decide⟩

theorem initial_energy_is_two :
    memberViolationEnergy initialAssignment regressionFormula = 2 := by decide

theorem target_energy_is_zero :
    memberViolationEnergy satisfyingAssignment regressionFormula = 0 := by decide

theorem initial_lagrangian_is_54 :
    informationLagrangian initialPopulation regressionFormula = 54 := by decide

theorem full_coordinated_flip_is_target :
    flipSet initialAssignment allCoordinates = satisfyingAssignment := by
  funext i
  fin_cases i <;> decide

theorem order_four_reaches_zero_energy :
    booleanEnergy (populationAfter allCoordinates) regressionFormula = 0 := by
  rw [show populationAfter allCoordinates =
    (fun _ : Fin 1 => satisfyingAssignment) by
      funext r
      exact full_coordinated_flip_is_target]
  decide

/-- Every one-coordinate perturbation has Lagrangian at least 56. -/
theorem no_order_one_response_below_56 :
    ∀ S : Finset (Fin 4), S.card = 1 →
      informationLagrangian (populationAfter S) regressionFormula ≥ 56 := by
  decide

/-- Every two-coordinate perturbation has Lagrangian at least 75. -/
theorem no_order_two_response_below_75 :
    ∀ S : Finset (Fin 4), S.card = 2 →
      informationLagrangian (populationAfter S) regressionFormula ≥ 75 := by
  decide

/-- Every three-coordinate perturbation has Lagrangian at least 56. -/
theorem no_order_three_response_below_56 :
    ∀ S : Finset (Fin 4), S.card = 3 →
      informationLagrangian (populationAfter S) regressionFormula ≥ 56 := by
  decide

/-- The full four-coordinate move lowers the implemented exact
Information-Lagrangian from 54 to 12. -/
theorem order_four_lagrangian_is_12 :
    informationLagrangian (populationAfter allCoordinates)
      regressionFormula = 12 := by decide

theorem fixed_orders_one_to_three_cannot_escape :
    (∀ S : Finset (Fin 4), S.card = 1 →
      54 < informationLagrangian (populationAfter S) regressionFormula) ∧
    (∀ S : Finset (Fin 4), S.card = 2 →
      54 < informationLagrangian (populationAfter S) regressionFormula) ∧
    (∀ S : Finset (Fin 4), S.card = 3 →
      54 < informationLagrangian (populationAfter S) regressionFormula) := by
  constructor
  · intro S hS
    exact lt_of_lt_of_le (by decide : 54 < 56)
      (no_order_one_response_below_56 S hS)
  constructor
  · intro S hS
    exact lt_of_lt_of_le (by decide : 54 < 75)
      (no_order_two_response_below_75 S hS)
  · intro S hS
    exact lt_of_lt_of_le (by decide : 54 < 56)
      (no_order_three_response_below_56 S hS)

/-!
## Required invariant interface

A future global resonance invariant must retain information about the
whole coordinated response, not only clause-local subsets of order <= 3.
The following exact response function is the audit interface. Its domain
contains all coordinate subsets; no polynomial-size representation or
universal escape property is claimed here.
-/

/-- Exact global coordinated response: post-perturbation Lagrangian for
each subset of coordinates. -/
def globalResonanceResponse (S : Finset (Fin 4)) : Nat :=
  informationLagrangian (populationAfter S) regressionFormula

theorem global_response_detects_order_four_escape :
    globalResonanceResponse allCoordinates = 12 ∧
    informationLagrangian initialPopulation regressionFormula = 54 := by
  exact ⟨order_four_lagrangian_is_12, initial_lagrangian_is_54⟩

end GlobalResonanceAudit
end SAT
end Complexity
end M311
