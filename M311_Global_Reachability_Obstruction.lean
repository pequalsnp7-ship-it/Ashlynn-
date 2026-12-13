import M311_Coupled_Population_Dynamics

/-!
# Global reachability audit for the current local M-311 controller

This file is intentionally a counterexample, not a claimed SAT solution.
It exhibits a satisfiable 3-CNF and a one-member population for which the
current exact Information-Lagrangian transition has a positive-energy
stationary state. Therefore strict local descent plus the current SEB
secondary score does not imply global zero-energy reachability.

A genuine global theorem requires a stronger transition mechanism and a
separately proved invariant. This counterexample prevents us from silently
promoting the local descent theorem into a universal SAT theorem.
-/

namespace M311
namespace Complexity
namespace SAT
namespace GlobalReachabilityAudit

private def x : Fin 3 := ⟨0, by decide⟩
private def y : Fin 3 := ⟨1, by decide⟩
private def z : Fin 3 := ⟨2, by decide⟩

private def pos (i : Fin 3) : Literal 3 := ⟨i, true⟩
private def neg (i : Fin 3) : Literal 3 := ⟨i, false⟩

/-- A five-clause 3-CNF with a satisfiable assignment. -/
def witnessFormula : CNF 3 :=
  [ [pos x, neg y, pos z]
  , [pos x, pos y, pos z]
  , [neg x, neg y, pos z]
  , [pos x, neg y, neg z]
  , [neg x, neg y, neg z] ]

/-- The positive-energy stationary assignment: x=false, y=true, z=false. -/
def stationaryAssignment : Assignment 3 :=
  fun i => if i = y then true else false

/-- A satisfying assignment: x=false, y=false, z=true. -/
def satisfyingAssignment : Assignment 3 :=
  fun i => if i = z then true else false

/-- The exhibited formula really is satisfiable. -/
theorem witnessFormula_is_sat : IsSAT witnessFormula := by
  refine ⟨satisfyingAssignment, ?_⟩
  decide

/-- The alleged stationary point has exactly one violated clause. -/
theorem stationaryAssignment_positive_energy :
    CoupledPopulation.memberViolationEnergy stationaryAssignment
      witnessFormula = 1 := by
  decide

/-- The one-member population used in the counterexample. -/
def stationaryPopulation : CoupledPopulation.Population 3 1 :=
  fun _ => stationaryAssignment

/-- In a one-member population, every candidate is a flip of one of the
three Boolean coordinates. None strictly lowers the actual integer
Information-Lagrangian at this state. -/
theorem no_lagrangian_decreasing_single_flip :
    ∀ q : Fin 1 × Fin 3,
      ¬ (CoupledPopulation.informationLagrangian
            (CoupledPopulation.flipMember stationaryPopulation q.1 q.2)
            witnessFormula <
          CoupledPopulation.informationLagrangian
            stationaryPopulation witnessFormula) := by
  intro q
  fin_cases q.1
  fin_cases q.2 <;> decide

/-- Consequently the exact spectral-ranked controller has no admissible
move and holds at this positive-energy state. -/
theorem exact_controller_is_stationary :
    CoupledPopulation.exactAdmissibleMoves stationaryPopulation
      witnessFormula = [] := by
  decide

theorem exact_controller_fixed_point :
    CoupledPopulation.exactCoupledStep stationaryPopulation
      witnessFormula = stationaryPopulation := by
  simp [CoupledPopulation.exactCoupledStep,
    exact_controller_is_stationary]

/-- The current exact local controller can be stationary even though the
input is SAT and its current population has positive Boolean energy. -/
theorem positive_energy_sat_trap :
    IsSAT witnessFormula ∧
    CoupledPopulation.booleanEnergy stationaryPopulation witnessFormula = 1 ∧
    CoupledPopulation.exactCoupledStep stationaryPopulation witnessFormula =
      stationaryPopulation := by
  refine ⟨witnessFormula_is_sat, ?_, exact_controller_fixed_point⟩
  decide


/-- A coordinated two-coordinate flip within one population member. -/
def flipPairMember (X : CoupledPopulation.Population 3 1)
    (r : Fin 1) (i j : Fin 3) : CoupledPopulation.Population 3 1 :=
  fun s k =>
    if s = r ∧ (k = i ∨ k = j) then !(X s k) else X s k

/-- The exhibited trap is escaped by a coordinated two-coordinate move:
flipping y and z reaches the independently verified satisfying assignment. -/
theorem two_coordinate_resonance_escapes_trap :
    CoupledPopulation.memberViolationEnergy
      (flipPairMember stationaryPopulation ⟨0, by decide⟩ y z ⟨0, by decide⟩)
      witnessFormula = 0 := by
  decide

/-- The two-coordinate transition is a genuine global move for this example:
it reaches zero energy, whereas the currently implemented one-coordinate
controller is fixed at positive energy. -/
theorem coordinated_escape_contrasts_local_trap :
    CoupledPopulation.exactCoupledStep stationaryPopulation witnessFormula =
      stationaryPopulation ∧
    CoupledPopulation.memberViolationEnergy
      (flipPairMember stationaryPopulation ⟨0, by decide⟩ y z ⟨0, by decide⟩)
      witnessFormula = 0 := by
  exact ⟨exact_controller_fixed_point, two_coordinate_resonance_escapes_trap⟩


end GlobalReachabilityAudit
end SAT
end Complexity
end M311
