import M311_SAT_Witness_Verifier

/-!
# Tiny SAT/UNSAT regression fixtures

These fixtures exercise the existing independent Boolean witness checker.
They are deliberately one-variable smoke tests, not performance benchmarks
and not evidence of a polynomial-time solver. The SAT fixture has a concrete
witness. The UNSAT fixture contains both polarities of the same variable.
-/

namespace M311
namespace Complexity
namespace SAT

/-- The sole variable in the one-variable regression fixtures. -/
def regressionVar : Fin 1 := ⟨0, by decide⟩

/-- Positive and negative literals over the same Boolean variable. -/
def regressionPositive : Literal 1 := ⟨regressionVar, true⟩
def regressionNegative : Literal 1 := ⟨regressionVar, false⟩

/-- SAT fixture: the formula requires the sole variable to be true. -/
def regressionSAT : CNF 1 := [[regressionPositive]]

/-- UNSAT fixture: the sole variable must be both true and false. -/
def regressionUNSAT : CNF 1 := [[regressionPositive], [regressionNegative]]

/-- The all-true assignment is accepted by the independent checker. -/
theorem regressionSAT_witness_accepted :
    checkWitness regressionSAT (fun _ => true) = true := by
  decide

/-- The SAT fixture has a satisfying assignment. -/
theorem regressionSAT_isSAT : IsSAT regressionSAT := by
  refine ⟨fun _ => true, ?_⟩
  decide

/-- No assignment is accepted for the contradictory fixture. -/
theorem regressionUNSAT_no_witness : ¬ IsSAT regressionUNSAT := by
  intro h
  rcases h with ⟨a, ha⟩
  simp [checkWitness, evalCNF, evalClause, evalLiteral,
    regressionUNSAT, regressionPositive, regressionNegative] at ha

/-- The generic witness checker correctly characterizes the SAT fixture. -/
theorem regressionSAT_semantics :
    checkWitness regressionSAT (fun _ => true) = true ∧
    CNFSatisfied (fun _ => true) regressionSAT := by
  constructor
  · exact regressionSAT_witness_accepted
  · exact (evalCNF_correct (fun _ => true) regressionSAT).mp
      regressionSAT_witness_accepted

end SAT
end Complexity
end M311
