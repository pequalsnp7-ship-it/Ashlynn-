import M311_Coupled_Population_Dynamics

/-!
# Coordinated resonance escape: a bounded, independently checked extension

This module preserves the known positive-energy SAT counterexample to the
single-coordinate controller and proves that one coordinated two-coordinate
transition escapes that exact trap. It is an instance theorem, not a universal
reachability theorem. The pair transition is kept separate from the existing
single-coordinate controller so its semantics remain auditable.
-/

namespace M311
namespace Complexity
namespace SAT
namespace CoordinatedResonance

open M311.CoupledPopulation

private def x : Fin 3 := ⟨0, by decide⟩
private def y : Fin 3 := ⟨1, by decide⟩
private def z : Fin 3 := ⟨2, by decide⟩

private def pos (i : Fin 3) : Literal 3 := ⟨i, true⟩
private def neg (i : Fin 3) : Literal 3 := ⟨i, false⟩

/-- The seven-clause satisfiable instance exposing the local trap. -/
def witnessFormula : CNF 3 :=
  [ [neg y, pos x, pos x]
  , [pos x, pos z, neg z]
  , [pos z, neg z, neg z]
  , [pos y, neg x, neg x]
  , [pos y, neg y, pos z]
  , [neg z, neg x, neg z]
  , [pos x, pos y, pos x] ]

/-- Positive-energy local state: x=false, y=true, z=true. -/
def stationaryAssignment : Assignment 3 :=
  fun i => if i = x then false else true

/-- The coordinated target: x=true, y=true, z=false. -/
def satisfyingAssignment : Assignment 3 :=
  fun i => if i = x then true else if i = y then true else false

def stationaryPopulation : Population 3 1 :=
  fun _ => stationaryAssignment

theorem witnessFormula_is_sat : IsSAT witnessFormula := by
  refine ⟨satisfyingAssignment, ?_⟩
  decide

theorem stationaryAssignment_positive_energy :
    memberViolationEnergy stationaryAssignment witnessFormula = 1 := by
  decide

/-- A simultaneous two-coordinate transition in one population member. -/
def flipPairMember {n K : ℕ} (X : Population n K)
    (r : Fin K) (i j : Fin n) : Population n K :=
  fun s k =>
    if s = r ∧ (k = i ∨ k = j) then !(X s k) else X s k

/-- The original one-coordinate controller is genuinely trapped here. -/
theorem no_lagrangian_decreasing_single_flip :
    ∀ q : Fin 1 × Fin 3,
      ¬ (informationLagrangian
            (flipMember stationaryPopulation q.1 q.2) witnessFormula <
          informationLagrangian stationaryPopulation witnessFormula) := by
  rintro ⟨r, i⟩
  fin_cases r
  fin_cases i <;> decide

theorem exact_controller_is_stationary :
    exactAdmissibleMoves stationaryPopulation witnessFormula = [] := by
  classical
  apply List.eq_nil_iff_forall_not_mem.mpr
  intro q hq
  have hmove := List.mem_filter.mp hq
  have hdecrease :
      informationLagrangian
          (flipMember stationaryPopulation q.1 q.2) witnessFormula <
        informationLagrangian stationaryPopulation witnessFormula :=
    of_decide_eq_true hmove.2
  exact (no_lagrangian_decreasing_single_flip q) hdecrease

theorem exact_controller_fixed_point :
    exactCoupledStep stationaryPopulation witnessFormula =
      stationaryPopulation := by
  simp [exactCoupledStep, exact_controller_is_stationary]

/-- The x/z coordinated resonance transition resolves both conflicting
clauses at once and reaches zero Boolean energy. -/
theorem coordinated_resonance_escapes_trap :
    booleanEnergy
      (flipPairMember stationaryPopulation ⟨0, by decide⟩ x z)
      witnessFormula = 0 := by
  decide

/-- The same coordinated transition strictly lowers the exact integer
Information-Lagrangian, not merely the Boolean clause count. -/
theorem coordinated_resonance_lagrangian_decreases :
    informationLagrangian
      (flipPairMember stationaryPopulation ⟨0, by decide⟩ x z)
      witnessFormula <
    informationLagrangian stationaryPopulation witnessFormula := by
  decide

/-- The old controller holds, while the separate coordinated transition
reaches a verified satisfying population member. -/
theorem coordinated_escape_contrasts_local_trap :
    exactCoupledStep stationaryPopulation witnessFormula =
      stationaryPopulation ∧
    booleanEnergy
      (flipPairMember stationaryPopulation ⟨0, by decide⟩ x z)
      witnessFormula = 0 := by
  exact ⟨exact_controller_fixed_point, coordinated_resonance_escapes_trap⟩

#print axioms witnessFormula_is_sat
#print axioms no_lagrangian_decreasing_single_flip
#print axioms coordinated_resonance_escapes_trap
#print axioms coordinated_resonance_lagrangian_decreases

end CoordinatedResonance
end SAT
end Complexity
end M311
