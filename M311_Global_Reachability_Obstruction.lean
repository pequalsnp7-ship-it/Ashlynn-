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

/-- A seven-clause 3-CNF with a satisfying assignment (tautological clauses retained). -/
def witnessFormula : CNF 3 :=
  [ [neg y, pos x, pos x]
  , [pos x, pos z, neg z]
  , [pos z, neg z, neg z]
  , [pos y, neg x, neg x]
  , [pos y, neg y, pos z]
  , [neg z, neg x, neg z]
  , [pos x, pos y, pos x] ]

/-- Positive-energy local minimum: x=false, y=true, z=true. -/
def stationaryAssignment : Assignment 3 :=
  fun i => if i = x then false else true

/-- A satisfying assignment, two coordinate flips away: x=true, y=true, z=false. -/
def satisfyingAssignment : Assignment 3 :=
  fun i => if i = x then true else if i = y then true else false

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
  rintro ⟨r, i⟩
  fin_cases r
  fin_cases i <;> decide

/-- Consequently the exact spectral-ranked controller has no admissible
move and holds at this positive-energy state. -/
theorem exact_controller_is_stationary :
    CoupledPopulation.exactAdmissibleMoves stationaryPopulation
      witnessFormula = [] := by
  classical
  apply List.eq_nil_iff_forall_not_mem.mpr
  intro q hq
  have hmove := List.mem_filter.mp hq
  have hdecrease :
      CoupledPopulation.informationLagrangian
          (CoupledPopulation.flipMember stationaryPopulation q.1 q.2)
          witnessFormula <
        CoupledPopulation.informationLagrangian stationaryPopulation
          witnessFormula := of_decide_eq_true hmove.2
  exact (no_lagrangian_decreasing_single_flip q) hdecrease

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


/-- Coordinated two-coordinate transition, representing a collective
resonance rather than a single-bit local move. -/
def flipPairMember (X : CoupledPopulation.Population 3 1)
    (r : Fin 1) : CoupledPopulation.Population 3 1 :=
  fun s k => if s = r ∧ (k = x ∨ k = z) then !(X s k) else X s k

theorem coordinated_resonance_escapes_trap :
    CoupledPopulation.booleanEnergy
      (flipPairMember stationaryPopulation ⟨0, by decide⟩)
      witnessFormula = 0 := by
  decide

theorem coordinated_escape_contrasts_local_trap :
    CoupledPopulation.exactCoupledStep stationaryPopulation witnessFormula =
      stationaryPopulation ∧
    CoupledPopulation.booleanEnergy
      (flipPairMember stationaryPopulation ⟨0, by decide⟩)
      witnessFormula = 0 := by
  exact ⟨exact_controller_fixed_point, coordinated_resonance_escapes_trap⟩

/-- Iterate the currently implemented exact local controller from the
positive-energy state. -/
def localControllerRun : Nat → CoupledPopulation.Population 3 1
  | 0 => stationaryPopulation
  | t + 1 =>
      CoupledPopulation.exactCoupledStep (localControllerRun t)
        witnessFormula

/-- Every finite iterate remains at the same positive-energy fixed point. -/
theorem localControllerRun_stays_trapped (t : Nat) :
    localControllerRun t = stationaryPopulation := by
  induction t with
  | zero => rfl
  | succ t ih =>
      simp [localControllerRun, ih, exact_controller_fixed_point]

/-- The current local controller never reaches zero energy on this SAT
instance, regardless of how many iterations it is allowed. -/
theorem localController_never_reaches_zero_energy (t : Nat) :
    CoupledPopulation.booleanEnergy (localControllerRun t)
      witnessFormula = 1 := by
  rw [localControllerRun_stays_trapped]
  exact stationaryAssignment_positive_energy

/-- Explicit refutation of universal reachability for the present local
controller: a satisfiable input and initial population exist for which no
finite number of controller iterations reaches a satisfying population. -/
theorem current_controller_not_globally_reachable :
    ∃ f : CNF 3, IsSAT f ∧
      ∃ X : CoupledPopulation.Population 3 1,
        CoupledPopulation.booleanEnergy X f = 1 ∧
        ∀ t : Nat,
          CoupledPopulation.booleanEnergy
            ((fun Y => CoupledPopulation.exactCoupledStep Y f)^[t] X) f ≠ 0 := by
  refine ⟨witnessFormula, witnessFormula_is_sat, stationaryPopulation,
    stationaryAssignment_positive_energy, ?_⟩
  intro t hzero
  have hrun : ∀ u : Nat,
      (fun Y => CoupledPopulation.exactCoupledStep Y witnessFormula)^[u]
        stationaryPopulation = localControllerRun u := by
    intro u
    induction u with
    | zero => rfl
    | succ u ih =>
        simp only [Function.iterate_succ_apply']
        calc
          CoupledPopulation.exactCoupledStep
              ((fun Y => CoupledPopulation.exactCoupledStep Y witnessFormula)^[u]
                stationaryPopulation) witnessFormula
              =
              CoupledPopulation.exactCoupledStep
                (localControllerRun u) witnessFormula := by
                  exact congrArg
                    (fun X => CoupledPopulation.exactCoupledStep X witnessFormula) ih
          _ = localControllerRun (u + 1) := rfl
  rw [hrun t, localController_never_reaches_zero_energy] at hzero
  omega


end GlobalReachabilityAudit
end SAT
end Complexity
end M311
