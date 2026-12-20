import M311_Coupled_Population_Dynamics

/-!
# Universal coordinated-transition obstruction

A concrete satisfiable 3-CNF and a positive-energy population that is
stationary not only under every one-coordinate flip, but under every
two-coordinate flip in the integrated exact controller.

This is a counterexample to the proposed universal fixed-point escape
claim for the present one-/two-coordinate transition rule. It does not
rule out a stronger transition rule with a separately proved invariant.
-/

namespace M311
namespace Complexity
namespace SAT
namespace PairLocalTrapAudit

open M311.CoupledPopulation

private def v0 : Fin 4 := ⟨0, by decide⟩
private def v1 : Fin 4 := ⟨1, by decide⟩
private def v2 : Fin 4 := ⟨2, by decide⟩
private def v3 : Fin 4 := ⟨3, by decide⟩

private def pos (i : Fin 4) : Literal 4 := ⟨i, true⟩
private def neg (i : Fin 4) : Literal 4 := ⟨i, false⟩

/-- A ten-clause 3-CNF. Repeated literals and tautological clauses are
permitted by the repository's CNF representation. -/
def witnessFormula : CNF 4 :=
  [ [pos v3, pos v0, pos v2]
  , [neg v1, neg v0, neg v0]
  , [neg v1, pos v2, neg v0]
  , [pos v1, pos v3, neg v1]
  , [pos v1, neg v0, pos v2]
  , [neg v3, pos v2, neg v3]
  , [neg v0, pos v0, pos v0]
  , [pos v0, neg v3, neg v2]
  , [pos v1, neg v3, pos v2]
  , [neg v2, neg v1, pos v3] ]

/-- The positive-energy state: (false,true,false,true). -/
def stationaryAssignment : Assignment 4 :=
  fun i => if i = v1 || i = v3 then true else false

/-- A satisfying assignment: (false,false,true,false). -/
def satisfyingAssignment : Assignment 4 :=
  fun i => i = v2

def stationaryPopulation : Population 4 1 :=
  fun _ => stationaryAssignment

theorem witnessFormula_is_sat : IsSAT witnessFormula := by
  refine ⟨satisfyingAssignment, ?_⟩
  decide

theorem stationaryAssignment_positive_energy :
    memberViolationEnergy stationaryAssignment witnessFormula = 1 := by
  decide

/-- No one-coordinate transition strictly decreases the actual integer
Information-Lagrangian at this satisfiable positive-energy state. -/
theorem no_decreasing_single :
    ∀ q : Fin 1 × Fin 4,
      ¬ (informationLagrangian
          (flipMember stationaryPopulation q.1 q.2) witnessFormula <
        informationLagrangian stationaryPopulation witnessFormula) := by
  rintro ⟨r, i⟩
  fin_cases r
  fin_cases i <;> decide

/-- No distinct two-coordinate transition strictly decreases the same
Information-Lagrangian. This checks every pair, not just the pair selected
by the spectral ranking. -/
theorem no_decreasing_pair :
    ∀ q : Fin 1 × (Fin 4 × Fin 4), q.2.1 ≠ q.2.2 →
      ¬ (informationLagrangian
          (flipPairMember stationaryPopulation q.1 q.2.1 q.2.2)
          witnessFormula <
        informationLagrangian stationaryPopulation witnessFormula) := by
  rintro ⟨r, ⟨i, j⟩⟩ hij
  fin_cases r
  fin_cases i <;> fin_cases j <;> decide

theorem exact_single_layer_stationary :
    exactAdmissibleMoves stationaryPopulation witnessFormula = [] := by
  classical
  apply List.eq_nil_iff_forall_not_mem.mpr
  intro q hq
  have hmove := List.mem_filter.mp hq
  have hdecrease :
      informationLagrangian (flipMember stationaryPopulation q.1 q.2)
        witnessFormula <
      informationLagrangian stationaryPopulation witnessFormula :=
    of_decide_eq_true hmove.2
  exact (no_decreasing_single q) hdecrease

theorem exact_pair_layer_stationary :
    exactAdmissiblePairMoves stationaryPopulation witnessFormula = [] := by
  classical
  apply List.eq_nil_iff_forall_not_mem.mpr
  intro q hq
  have hmove := List.mem_filter.mp hq
  have hdistinct : q.2.1 ≠ q.2.2 := by
    simp [pairCandidateMoves] at hmove
    exact hmove.1.2
  have hdecrease :
      informationLagrangian
          (flipPairMember stationaryPopulation q.1 q.2.1 q.2.2)
          witnessFormula <
        informationLagrangian stationaryPopulation witnessFormula :=
    of_decide_eq_true hmove.2
  exact (no_decreasing_pair q hdistinct) hdecrease

/-- The integrated exact controller is a fixed point at positive Boolean
energy even though the input formula is satisfiable. -/
theorem integrated_controller_positive_energy_fixed_point :
    IsSAT witnessFormula ∧
    booleanEnergy stationaryPopulation witnessFormula = 1 ∧
    exactCoupledStep stationaryPopulation witnessFormula =
      stationaryPopulation := by
  refine ⟨witnessFormula_is_sat, ?_, ?_⟩
  · decide
  · simp [exactCoupledStep, exact_single_layer_stationary,
      exact_pair_layer_stationary, exactCoordinatedPairStep]

/-- Hence no universal theorem asserting that the current integrated
one-/two-coordinate controller escapes every positive-energy SAT fixed
point can be proved: this instance is a counterexample. -/
theorem not_universally_escaping :
    ¬ (∀ (f : CNF 4) (X : Population 4 1),
      IsSAT f → booleanEnergy X f > 0 →
      exactCoupledStep X f ≠ X) := by
  intro hall
  have h := hall witnessFormula stationaryPopulation
    witnessFormula_is_sat (by decide)
  exact h (integrated_controller_positive_energy_fixed_point.2.2)

#print axioms integrated_controller_positive_energy_fixed_point
#print axioms not_universally_escaping

end PairLocalTrapAudit
end SAT
end Complexity
end M311
