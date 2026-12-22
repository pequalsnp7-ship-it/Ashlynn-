import M311_CNF_Population_Response_Aggregation
import M311_Population_Spectral_SEB

/-!
# Audit: what SEB spectral participation can and cannot determine

The complete-graph SEB spectrum is computed from the Boolean population X.
The aggregate clause-response tensor also depends on the encoded formula.
This file records a minimal exact counterexample to any proposed theorem
that tries to infer a universally improving Boolean direction from SEB
spectral participation alone, without a proved formula-coupling invariant.

This is not a refutation of every possible M-311 structural law. It identifies
the missing coupling: PHG/IHO/SEB state must carry a mathematically specified,
sound relation to the formula-dependent response coefficients.
-/

namespace M311
namespace GlobalResponse
namespace StructuralLawAudit

open M311.Complexity.SAT
open M311.CoupledPopulation
open M311.PopulationSpectrum

private def onlyVar : Fin 1 := ⟨0, by decide⟩
private def pos : Literal 1 := ⟨onlyVar, true⟩
private def neg : Literal 1 := ⟨onlyVar, false⟩

/-- One-clause formula violated at the all-false assignment. -/
def positiveFormula : ThreeCNF 1 :=
  [{ left := pos, middle := pos, right := pos }]

/-- Opposite-polarity formula, with exactly the same variable incidence. -/
def negativeFormula : ThreeCNF 1 :=
  [{ left := neg, middle := neg, right := neg }]

def baseAssignment : Assignment 1 := fun _ => false
def toggleDirection : Assignment 1 := fun _ => true

def oneMemberPopulation : Population 1 1 := fun _ => baseAssignment

/-- Exact same SEB population state, hence same consensus/transverse data. -/
theorem same_population_spectral_participation :
    spectralParticipation oneMemberPopulation onlyVar =
      spectralParticipation oneMemberPopulation onlyVar := rfl

/-- For the positive formula, toggling the only variable improves by one. -/
theorem positive_formula_direction_response :
    cnfResponse baseAssignment toggleDirection positiveFormula = -1 := by
  decide

/-- For the negative formula, the identical direction worsens by one. -/
theorem negative_formula_direction_response :
    cnfResponse baseAssignment toggleDirection negativeFormula = 1 := by
  decide

/-- Both formulas start with the same positive violation count. -/
theorem same_initial_violation_count :
    cnfViolationCount baseAssignment positiveFormula =
      cnfViolationCount baseAssignment negativeFormula := by
  decide

/-- The same population and SEB spectral participation coexist with opposite
signs of the exact response. Therefore spectral participation by itself
cannot determine the sign of aggregate Boolean response. -/
theorem spectrum_alone_does_not_determine_response_sign :
    cnfResponse baseAssignment toggleDirection positiveFormula < 0 ∧
    0 < cnfResponse baseAssignment toggleDirection negativeFormula := by
  exact ⟨positive_formula_direction_response ▸ by decide,
    negative_formula_direction_response ▸ by decide⟩

/-- A direction rule whose input is only the population cannot be guaranteed
to improve both formula polarities at this same population. -/
theorem no_population_only_direction_is_universally_improving
    (D : Population 1 1) :
    ¬ (cnfResponse (oneMemberPopulation 0) (D 0) positiveFormula < 0 ∧
       cnfResponse (oneMemberPopulation 0) (D 0) negativeFormula < 0) := by
  intro h
  by_cases hd : D 0 onlyVar
  · have hp := h.1
    have hn := h.2
    simp [cnfResponse, positiveFormula, negativeFormula, baseAssignment,
      toggleDirection, oneMemberPopulation, onlyVar, pos, neg,
      literalFalseIndicator, clauseResponse, toggledIndicator, applyDirection,
      hd, evalLiteral, evalClause] at hp hn
    omega
  · have hp := h.1
    have hn := h.2
    simp [cnfResponse, positiveFormula, negativeFormula, baseAssignment,
      toggleDirection, oneMemberPopulation, onlyVar, pos, neg,
      literalFalseIndicator, clauseResponse, toggledIndicator, applyDirection,
      hd, evalLiteral, evalClause] at hp hn
    omega

end StructuralLawAudit
end GlobalResponse
end M311
