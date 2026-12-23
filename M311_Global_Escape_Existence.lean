import M311_CNF_Population_Response_Aggregation

/-!
# Global escape existence: exact theorem and algorithmic boundary

This file proves the global descent direction that follows from satisfiability.
The direction is explicitly constructed from a satisfying target assignment.
It is therefore an existence theorem, not an executable M-311 move selector:
using this direction in an algorithm would leak the SAT witness.

The missing algorithmic theorem is a witness-independent mechanism that
produces this direction or a separately checkable UNSAT certificate with
polynomial bit cost.
-/

namespace M311
namespace GlobalResponse

open M311.Complexity.SAT

variable {n : ℕ}

/-- The coordinated Boolean direction from a current assignment to a target. -/
def directionToward (current target : Assignment n) : Assignment n :=
  fun i => if current i = target i then false else true

/-- Applying the direction toward a target reaches that target exactly. -/
theorem applyDirection_directionToward
    (current target : Assignment n) :
    applyDirection current (directionToward current target) = target := by
  funext i
  cases hc : current i <;> cases ht : target i <;>
    simp [applyDirection, directionToward, hc, ht, Bool.xor]

/-- Exact global response along the direction to any target assignment. -/
theorem cnf_response_toward_target
    (current target : Assignment n) (f : ThreeCNF n) :
    cnfResponse current (directionToward current target) f =
      cnfViolationCount target f - cnfViolationCount current f := by
  rw [cnf_response_eq_total_violation_delta]
  rw [applyDirection_directionToward]

/-- If the target satisfies every clause and the current assignment has
positive energy, the coordinated target direction has strictly negative
aggregate response. -/
theorem target_direction_strictly_improves
    (current target : Assignment n) (f : ThreeCNF n)
    (htarget : cnfViolationCount target f = 0)
    (hpositive : 0 < cnfViolationCount current f) :
    cnfResponse current (directionToward current target) f < 0 := by
  rw [cnf_response_toward_target, htarget]
  omega

/-- Global escape existence follows from satisfiability and positive energy.
This theorem is witness-dependent: the returned direction is defined using
the satisfying assignment. It does not provide a witness-independent
algorithm for finding the direction. -/
theorem global_escape_exists_of_sat
    (current : Assignment n) (f : ThreeCNF n)
    (hsat : ∃ target, cnfViolationCount target f = 0)
    (hpositive : 0 < cnfViolationCount current f) :
    ∃ direction, cnfResponse current direction f < 0 := by
  obtain ⟨target, htarget⟩ := hsat
  exact ⟨directionToward current target,
    target_direction_strictly_improves current target f htarget hpositive⟩

/-- The global escape theorem is exact: its response equals the negative
current violation count when the target has zero violation. -/
theorem global_escape_response_exact
    (current target : Assignment n) (f : ThreeCNF n)
    (htarget : cnfViolationCount target f = 0) :
    cnfResponse current (directionToward current target) f =
      - cnfViolationCount current f := by
  rw [cnf_response_toward_target, htarget]
  omega

/--
Exact characterization of global descent: a coordinated direction has
negative aggregate response iff the assignment reached by that direction
has strictly lower CNF violation count. This is a mathematical equivalence,
not an efficient direction-selection procedure.
-/
theorem negative_response_iff_lower_energy_target
    (current : Assignment n) (f : ThreeCNF n) :
    (∃ direction, cnfResponse current direction f < 0) ↔
      (∃ target, cnfViolationCount target f <
        cnfViolationCount current f) := by
  constructor
  · rintro ⟨direction, hdirection⟩
    refine ⟨applyDirection current direction, ?_⟩
    have hdelta :=
      cnf_response_eq_total_violation_delta current direction f
    rw [hdelta] at hdirection
    exact hdirection
  · rintro ⟨target, htarget⟩
    refine ⟨directionToward current target, ?_⟩
    rw [cnf_response_toward_target]
    exact htarget

end GlobalResponse
end M311
