import M311_SAT_Witness_Verifier
import Mathlib

/-!
# Radius-three local-descent obstruction for a satisfiable 3-CNF

A kernel-checkable regression for local Boolean descent. The formula has
a satisfying assignment, while the designated initial assignment has one
violated clause and no simultaneous flip of at most three variables reduces
that energy. A four-variable flip reaches a satisfying assignment.

This refutes this radius-three descent rule only. It is not a lower bound
for arbitrary algorithms and does not refute the full M-311 architecture.
-/

namespace M311
namespace Complexity
namespace SAT
namespace RadiusThreeRegression

private def v0 : Fin 8 := ⟨0, by decide⟩
private def v1 : Fin 8 := ⟨1, by decide⟩
private def v2 : Fin 8 := ⟨2, by decide⟩
private def v3 : Fin 8 := ⟨3, by decide⟩
private def v4 : Fin 8 := ⟨4, by decide⟩
private def v5 : Fin 8 := ⟨5, by decide⟩
private def v6 : Fin 8 := ⟨6, by decide⟩
private def v7 : Fin 8 := ⟨7, by decide⟩

private def pos (i : Fin 8) : Literal 8 := ⟨i, true⟩
private def neg (i : Fin 8) : Literal 8 := ⟨i, false⟩

/-- The explicit eleven-clause 3-CNF regression instance. -/
def regressionFormula : CNF 8 :=
  [ [pos v7, pos v4, pos v3]
  , [pos v0, pos v4, neg v7]
  , [neg v4, pos v2, pos v0]
  , [neg v7, neg v4, neg v2]
  , [pos v7, pos v6, pos v1]
  , [neg v2, pos v1, pos v4]
  , [neg v2, neg v5, pos v7]
  , [neg v7, neg v4, pos v1]
  , [neg v1, pos v6, neg v0]
  , [neg v1, pos v5, neg v4]
  , [neg v0, pos v3, neg v6] ]

/-- Initial state: (0,1,1,0,1,1,0,1). -/
def initialAssignment : Assignment 8 :=
  fun i => decide (i.val ∈ [1, 2, 4, 5, 7])

/-- Satisfying state: (0,0,1,0,1,0,1,0). -/
def satisfyingAssignment : Assignment 8 :=
  fun i => decide (i.val ∈ [2, 4, 6])

/-- Flip exactly the coordinates in S. -/
def flipCoordinates (a : Assignment 8) (S : Finset (Fin 8)) :
    Assignment 8 :=
  fun i => if i ∈ S then !(a i) else a i

/-- Exact number of violated clauses. -/
def violationEnergy (a : Assignment 8) : Nat :=
  (regressionFormula.filter fun c => !(evalClause a c)).length

theorem every_clause_has_width_three :
    ∀ c, c ∈ regressionFormula → c.length = 3 := by
  decide

theorem initial_energy_one : violationEnergy initialAssignment = 1 := by
  decide

theorem regression_formula_is_sat : IsSAT regressionFormula := by
  refine ⟨satisfyingAssignment, ?_⟩
  decide

theorem satisfying_assignment_energy_zero :
    violationEnergy satisfyingAssignment = 0 := by
  decide

/-- Every flip set of cardinality at most three leaves at least one
clause violated. The finite universal statement is checked by Lean. -/
theorem no_radius_three_energy_descent :
    ∀ S : Finset (Fin 8), S.card ≤ 3 →
      1 ≤ violationEnergy (flipCoordinates initialAssignment S) := by
  decide

theorem no_radius_three_move_reaches_sat :
    ∀ S : Finset (Fin 8), S.card ≤ 3 →
      violationEnergy (flipCoordinates initialAssignment S) ≠ 0 := by
  intro S hS hzero
  have hpos := no_radius_three_energy_descent S hS
  omega

/-- Flipping coordinates 1, 5, 6, and 7 reaches a satisfying state. -/
def fourCoordinateMove : Finset (Fin 8) := {v1, v5, v6, v7}

theorem four_coordinate_move_has_card_four :
    fourCoordinateMove.card = 4 := by
  decide

theorem four_coordinate_move_reaches_sat :
    violationEnergy
      (flipCoordinates initialAssignment fourCoordinateMove) = 0 := by
  decide

theorem witness_is_four_flips_away :
    (Finset.univ.filter fun i =>
      initialAssignment i ≠ satisfyingAssignment i).card = 4 := by
  decide

end RadiusThreeRegression
end SAT
end Complexity
end M311
