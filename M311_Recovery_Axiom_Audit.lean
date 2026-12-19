import M311_Polynomial_Potential_Bound
import M311_Coordinated_Resonance_Escape
import M311_Unified_State_Commuting_Bridge
import M311_IHO_Frequency_Plucker_Exact
import M311_SAT_UNSAT_Certificate
import M311_SAT_Register_Bridge
import M311_NSIS_Composed_Progress_Kernel
import M311_Deterministic_Innovation
import M311_Lossless_Assignment_Grassmannian
import Ashlynn_NSIS_M311_Complexity_Bounds



/-!
Explicit dependency-axiom audit for the recovered proof-path declarations.
A successful build elaborates these commands against the pinned Lean kernel.
Inspect the emitted axioms for sorryAx or project-added axioms before issuing
any stronger certificate. This audit is not itself a proof of P = NP.
-/

#print axioms M311.CoupledPopulation.informationLagrangian_polynomial_bound
#print axioms M311.CoupledPopulation.exact_controller_accepted_moves_polynomial_bound
#print axioms M311.CoupledPopulation.exact_controller_fixed_point_polynomial_bound
#print axioms M311.CoupledPopulation.exactCoupledStep_decreases_of_ne
#print axioms M311.CoupledPopulation.exactCoordinatedPairStep_decreases
#print axioms M311.Complexity.SAT.CoordinatedResonance.exact_controller_uses_coordinated_escape
#print axioms M311.Complexity.SAT.CoordinatedResonance.coordinated_escape_contrasts_local_trap
#print axioms M311.Complexity.SAT.PotentialBound.exact_controller_reaches_fixed_point_bounded
#print axioms M311.Unified.stepM311_commutes
#print axioms M311.Unified.iterateM311_commutes
#print axioms M311.ExactIHOPlucker.pluckerOf_satisfies_klein
#print axioms M311.ExactIHOPlucker.EncodedFrequencyPluckerState.plucker_on_klein
#print axioms M311.ExactIHOPlucker.EncodedFrequencyPluckerState.joint_admissible


#print axioms M311.Complexity.SAT.unsat_certificate_sound
#print axioms M311.Complexity.SAT.unsat_certificate_complete
#print axioms M311.Complexity.SAT.unsat_iff_has_checked_certificate
#print axioms M311.Complexity.SAT.RegisterBridge.registerSAT_iff_IsSAT
#print axioms M311.Complexity.SAT.RegisterBridge.registerUNSAT_iff_not_IsSAT
#print axioms M311.Complexity.SAT.RegisterBridge.registerBankDecision_correct
#print axioms M311.Complexity.SAT.RegisterBridge.registerBankDecision_no_iff

#print axioms M311.Complexity.SAT.RegisterBridge.check_encoded_assignment
#print axioms M311.Complexity.SAT.RegisterBridge.register_bank_cardinality
#print axioms M311.Complexity.SAT.canonical_unsat_certificate_cardinality
#print axioms M311.NSIS.Architecture.goal_reachable
#print axioms M311.Complexity.Innovation.every_free_coordinate_changes
#print axioms M311.Geometry.AssignmentCodec.decodeAssignment_encodeAssignment
#print axioms M311.Geometry.AssignmentCodec.encodeAssignment_injective
#print axioms AshlynnNSIS.M311.Complexity.Target4.total_bit_cost_bound
#print axioms AshlynnNSIS.M311.Complexity.Target4.uniform_model_meets_target4
