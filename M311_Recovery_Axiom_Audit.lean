import M311_Polynomial_Potential_Bound
import M311_Unified_State_Commuting_Bridge
import M311_IHO_Frequency_Plucker_Exact
import M311_SAT_UNSAT_Certificate
import M311_SAT_Register_Bridge


/-!
Explicit dependency-axiom audit for the recovered proof-path declarations.
A successful build elaborates these commands against the pinned Lean kernel.
Inspect the emitted axioms for sorryAx or project-added axioms before issuing
any stronger certificate. This audit is not itself a proof of P = NP.
-/

#print axioms M311.CoupledPopulation.informationLagrangian_polynomial_bound
#print axioms M311.CoupledPopulation.exact_controller_accepted_moves_polynomial_bound
#print axioms M311.CoupledPopulation.exact_controller_fixed_point_polynomial_bound
#print axioms M311.Complexity.SAT.PotentialBound.exact_controller_reaches_fixed_point_bounded
#print axioms M311.Unified.stepM311_commutes
#print axioms M311.Unified.iterateM311_commutes
#print axioms M311.ExactIHOPlucker.pluckerOf_satisfies_klein


#print axioms M311.Complexity.SAT.unsat_certificate_sound
#print axioms M311.Complexity.SAT.unsat_certificate_complete
#print axioms M311.Complexity.SAT.unsat_iff_has_checked_certificate
#print axioms M311.Complexity.SAT.RegisterBridge.registerSAT_iff_IsSAT
#print axioms M311.Complexity.SAT.RegisterBridge.registerUNSAT_iff_not_IsSAT
#print axioms M311.Complexity.SAT.RegisterBridge.registerBankDecision_correct
#print axioms M311.Complexity.SAT.RegisterBridge.registerBankDecision_no_iff
