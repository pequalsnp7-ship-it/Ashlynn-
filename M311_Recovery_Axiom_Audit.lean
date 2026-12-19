import M311_Polynomial_Potential_Bound
import M311_Coordinated_Resonance_Escape
import M311_Global_Reachability_Obstruction
import M311_Unified_State_Commuting_Bridge
import M311_IHO_Frequency_Plucker_Exact

/-!
Explicit dependency-axiom audit for the recovered theorem boundary.
A successful build elaborates these commands against the pinned Lean kernel.
Inspect the emitted axioms for sorryAx or project-added axioms before issuing
any stronger certificate. This is not itself a proof of P = NP.
-/

#print axioms M311.CoupledPopulation.informationLagrangian_polynomial_bound
#print axioms M311.CoupledPopulation.exact_controller_accepted_moves_polynomial_bound
#print axioms M311.CoupledPopulation.exact_controller_fixed_point_polynomial_bound
#print axioms M311.Complexity.SAT.PotentialBound.exact_controller_reaches_fixed_point_bounded
#print axioms M311.Complexity.SAT.GlobalReachabilityAudit.current_controller_not_globally_reachable
#print axioms M311.Complexity.SAT.CoordinatedResonance.coordinated_resonance_escapes_trap
#print axioms M311.Complexity.SAT.CoordinatedResonance.coordinated_resonance_lagrangian_decreases
#print axioms M311.Unified.stepM311_commutes
#print axioms M311.Unified.iterateM311_commutes
#print axioms M311.ExactIHOPlucker.pluckerOf_satisfies_klein
