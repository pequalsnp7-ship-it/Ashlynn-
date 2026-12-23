import M311_Boolean_Statewide_Response
import M311_Coupled_Population_Dynamics

/-!
# CNF- and population-wide Boolean response aggregation

This module sums the exact per-clause Boolean response over a 3-CNF and
then over every member of a finite M-311 population. It deliberately
separates this accounting identity from the still-unproved global
resonance/escape law.
-/

namespace M311
namespace GlobalResponse

open M311.Complexity.SAT
open M311.CoupledPopulation

variable {n K : ℕ}

/-- A three-literal clause, retaining repeated variables and polarities. -/
structure ThreeClause (n : ℕ) where
  left : Literal n
  middle : Literal n
  right : Literal n
  deriving DecidableEq, Repr

abbrev ThreeCNF (n : ℕ) := List (ThreeClause n)

/-- Integer indicator of violation of one three-literal clause. -/
def threeClauseViolation (a : Assignment n) (c : ThreeClause n) : ℤ :=
  if evalClause a [c.left, c.middle, c.right] then 0 else 1

/-- Total number of violated clauses, represented exactly over ℤ. -/
def cnfViolationCount (a : Assignment n) (f : ThreeCNF n) : ℤ :=
  (f.map (threeClauseViolation a)).sum

/-- Sum of exact per-clause responses for one coordinated variable direction. -/
def cnfResponse (a d : Assignment n) (f : ThreeCNF n) : ℤ :=
  (f.map fun c =>
    clauseResponse
      (literalFalseIndicator a c.left)
      (literalFalseIndicator a c.middle)
      (literalFalseIndicator a c.right)
      (if d c.left.varIndex then 1 else 0)
      (if d c.middle.varIndex then 1 else 0)
      (if d c.right.varIndex then 1 else 0)).sum

/-- The full CNF response is exactly the change in its total violation count. -/
theorem cnf_response_eq_total_violation_delta
    (a d : Assignment n) (f : ThreeCNF n) :
    cnfResponse a d f =
      cnfViolationCount (applyDirection a d) f -
        cnfViolationCount a f := by
  induction f with
  | nil => simp [cnfResponse, cnfViolationCount]
  | cons c cs ih =>
      change
        clauseResponse
          (literalFalseIndicator a c.left)
          (literalFalseIndicator a c.middle)
          (literalFalseIndicator a c.right)
          (if d c.left.varIndex then 1 else 0)
          (if d c.middle.varIndex then 1 else 0)
          (if d c.right.varIndex then 1 else 0) +
          cnfResponse a d cs =
        (threeClauseViolation (applyDirection a d) c +
            cnfViolationCount (applyDirection a d) cs) -
          (threeClauseViolation a c + cnfViolationCount a cs)
      rw [three_literal_clause_response_is_boolean_delta]
      rw [ih]
      simp only [threeClauseViolation]
      omega

/-- Population-wide response: sum over every member and every clause. -/
def populationResponse (X : Population n K) (D : Population n K)
    (f : ThreeCNF n) : ℤ :=
  ∑ r : Fin K, cnfResponse (X r) (D r) f

/-- Population-wide violation count, summed over all conformations. -/
def populationViolationCount (X : Population n K) (f : ThreeCNF n) : ℤ :=
  ∑ r : Fin K, cnfViolationCount (X r) f

/-- Aggregation commutes exactly with population summation. -/
theorem population_response_eq_total_violation_delta
    (X D : Population n K) (f : ThreeCNF n) :
    populationResponse X D f =
      populationViolationCount
          (fun r i => applyDirection (X r) (D r) i) f -
        populationViolationCount X f := by
  unfold populationResponse populationViolationCount
  rw [← Finset.sum_sub_distrib]
  apply Finset.sum_congr rfl
  intro r hr
  exact cnf_response_eq_total_violation_delta (X r) (D r) f

/--
The exact aggregation theorem is an accounting identity, not a direction
existence theorem. A separate M-311 structural invariant must connect the
current population's SEB/PHG/IHO/Newton-Rotor state to a direction D and
prove either strict negative aggregate response or a separately checkable
UNSAT certificate. No such implication is assumed or fabricated here.
-/
def StrictlyImprovingPopulationDirection
    (X D : Population n K) (f : ThreeCNF n) : Prop :=
  populationResponse X D f < 0

end GlobalResponse
end M311
