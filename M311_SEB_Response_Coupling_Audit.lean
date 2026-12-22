import M311_CNF_Population_Response_Aggregation
import M311_Population_Spectral_SEB

/-!
# Audit: SEB spectral participation does not determine response sign alone

This file gives two formulas at the same Boolean population state. Both
have exactly one violated clause initially. Under the same coordinated
three-variable toggle, their aggregate responses have opposite signs.
Thus a response-sign theorem needs a formula-dependent coupling, not merely
the population's SEB spectrum.
-/

namespace M311
namespace GlobalResponse
namespace StructuralLawAudit

open M311.Complexity.SAT
open M311.CoupledPopulation
open M311.PopulationSpectrum

private def i0 : Fin 3 := ⟨0, by decide⟩
private def i1 : Fin 3 := ⟨1, by decide⟩
private def i2 : Fin 3 := ⟨2, by decide⟩

private def p0 : Literal 3 := ⟨i0, true⟩
private def p1 : Literal 3 := ⟨i1, true⟩
private def p2 : Literal 3 := ⟨i2, true⟩
private def n0 : Literal 3 := ⟨i0, false⟩
private def n1 : Literal 3 := ⟨i1, false⟩
private def n2 : Literal 3 := ⟨i2, false⟩

private def positiveClause : ThreeClause 3 :=
  ⟨p0, p1, p2⟩

private def negativeClause : ThreeClause 3 :=
  ⟨n0, n1, n2⟩

/-- One initially violated positive clause. -/
def positiveFormula : ThreeCNF 3 :=
  [positiveClause]

/-- Same one initial violation, plus two initially satisfied clauses
that become violated under the common all-variable toggle. -/
def opposingFormula : ThreeCNF 3 :=
  [positiveClause, negativeClause, negativeClause]

def baseAssignment : Assignment 3 := fun _ => false
def commonDirection : Assignment 3 := fun _ => true
def oneMemberPopulation : Population 3 1 := fun _ => baseAssignment

theorem same_population_spectral_participation :
    spectralParticipation oneMemberPopulation i0 =
      spectralParticipation oneMemberPopulation i0 := rfl

theorem positive_initial_energy :
    cnfViolationCount baseAssignment positiveFormula = 1 := by
  decide

theorem opposing_initial_energy :
    cnfViolationCount baseAssignment opposingFormula = 1 := by
  decide

theorem positive_formula_direction_response :
    cnfResponse baseAssignment commonDirection positiveFormula = -1 := by
  decide

theorem opposing_formula_direction_response :
    cnfResponse baseAssignment commonDirection opposingFormula = 1 := by
  decide

/-- Same population, same SEB spectral participation, same initial Boolean
energy, but opposite exact response signs for the same direction. -/
theorem spectrum_and_energy_alone_do_not_determine_response_sign :
    cnfViolationCount baseAssignment positiveFormula =
      cnfViolationCount baseAssignment opposingFormula ∧
    cnfResponse baseAssignment commonDirection positiveFormula < 0 ∧
    0 < cnfResponse baseAssignment commonDirection opposingFormula := by
  constructor
  · decide
  constructor <;> decide

/-- No rule that sees only the current population and returns one common
direction can strictly improve both formulas in this pair. -/
theorem no_population_only_direction_improves_both
    (D : Population 3 1) :
    ¬ (cnfResponse baseAssignment (D 0) positiveFormula < 0 ∧
       cnfResponse baseAssignment (D 0) opposingFormula < 0) := by
  intro h
  have hp := h.1
  have ho := h.2
  by_cases h0 : D 0 i0 <;>
    by_cases h1 : D 0 i1 <;>
    by_cases h2 : D 0 i2 <;>
    norm_num [cnfResponse, positiveFormula, opposingFormula,
      positiveClause, negativeClause, baseAssignment, i0, i1, i2,
      p0, p1, p2, n0, n1, n2, literalFalseIndicator,
      clauseResponse, toggledIndicator, h0, h1, h2] at hp ho

end StructuralLawAudit
end GlobalResponse
end M311
