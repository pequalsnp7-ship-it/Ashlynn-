import M311_SAT_Radius_Three_Obstruction
import M311_SEB_NonProgress_Witness
import Mathlib

/-!
# SAT / SEB coupling audit

This module deliberately tests the controller-only lift currently present
in the checked source. NSISSEBTransition constrains the frequency controller;
it does not update or even carry a Boolean SAT population. The product state
below makes that boundary explicit rather than inventing a rotor equation.

The result is diagnostic: a controller-only SEB step leaves the Boolean
assignment unchanged, so it cannot escape the radius-three obstruction.
This is NOT a claim about a future source-backed population/rotor transition.
-/

namespace M311
namespace Complexity
namespace SAT
namespace SEBCouplingAudit

open M311.Bitcoin.Entry11
open M311.Complexity.SAT.RadiusThreeRegression

/-- Explicit product used only to audit the current controller-only bridge. -/
structure ControllerSATState where
  controller : FrequencyState
  assignment : Assignment 8

/-- Lift the current SEB controller relation without adding SAT dynamics. -/
def ControllerOnlyStep (a b : ControllerSATState) : Prop :=
  SEBTransition a.controller b.controller ∧ b.assignment = a.assignment

/-- The regression's obstructed Boolean state paired with the admissible
stationary controller state. -/
def initialCoupledState : ControllerSATState :=
  { controller := stationaryAdmissibleState
    assignment := initialAssignment }

theorem controller_only_step_preserves_assignment
    {a b : ControllerSATState} (h : ControllerOnlyStep a b) :
    b.assignment = a.assignment :=
  h.2

/-- The current SEB controller can remain stationary while the Boolean
assignment remains at the radius-three obstruction. -/
theorem obstructed_product_state_has_controller_self_loop :
    ControllerOnlyStep initialCoupledState initialCoupledState := by
  constructor
  · exact stationary_state_is_seb_self_loop
  · rfl

/-- Any single controller-only step from the obstructed assignment keeps
its exact violation energy at one. -/
theorem controller_only_step_keeps_energy_one
    {s t : ControllerSATState}
    (hs : s.assignment = initialAssignment)
    (hstep : ControllerOnlyStep s t) :
    violationEnergy t.assignment = 1 := by
  rw [controller_only_step_preserves_assignment hstep, hs]
  exact initial_energy_one

/-- Consequently, the present controller-only bridge cannot produce a SAT
assignment from this regression state in one step. -/
theorem controller_only_step_cannot_solve_regression
    {s t : ControllerSATState}
    (hs : s.assignment = initialAssignment)
    (hstep : ControllerOnlyStep s t) :
    violationEnergy t.assignment ≠ 0 := by
  rw [controller_only_step_keeps_energy_one hs hstep]
  decide

end SEBCouplingAudit
end SAT
end Complexity
end M311
