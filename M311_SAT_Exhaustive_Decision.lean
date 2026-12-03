import M311_SAT_Witness_Verifier

/-!
# Exhaustive SAT decision baseline

This module closes the semantic decision boundary by defining a finite,
exhaustive decision procedure over all Boolean assignments. It is a reference
baseline, not a polynomial-time algorithm: its search space has 2^n
assignments. Its purpose is to give the M-311 implementation an exact
soundness/completeness target for both SAT and UNSAT.
-/

namespace M311
namespace Complexity
namespace SAT

/-- Exhaustive finite decision over every Boolean assignment. -/
def exhaustiveDecision {n : ℕ} (f : CNF n) : Bool :=
  decide (∃ a : Assignment n, checkWitness f a = true)

/-- The exhaustive decision procedure returns YES exactly for SAT formulas. -/
theorem exhaustiveDecision_correct {n : ℕ} (f : CNF n) :
    exhaustiveDecision f = true ↔ IsSAT f := by
  simp [exhaustiveDecision, IsSAT]

/-- NO from exhaustive decision means no satisfying assignment exists. -/
theorem exhaustiveDecision_no_iff {n : ℕ} (f : CNF n) :
    exhaustiveDecision f = false ↔ ¬ IsSAT f := by
  simp [exhaustiveDecision, IsSAT]

/-- The finite assignment space has exactly 2^n elements. -/
theorem assignment_space_cardinality (n : ℕ) :
    Fintype.card (Assignment n) = 2 ^ n := by
  simp [Assignment, Fintype.card_fun]

/--
The exhaustive baseline's candidate space is exponential in the number of
Boolean variables. This count is not a lower bound for all possible SAT
algorithms; it records only the cost scale of this reference procedure.
-/
theorem exhaustive_candidate_count (n : ℕ) :
    Fintype.card (Assignment n) = 2 ^ n :=
  assignment_space_cardinality n

end SAT
end Complexity
end M311
