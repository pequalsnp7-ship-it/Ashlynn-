import M311

/-!
# M-311 theorem-root axiom audit

This file forces Lean to print the trusted axioms used by the principal
SAT-verifier, population-semantics, SEB-controller, and progress-obstruction
theorem roots. CI rejects any root whose dependency closure contains sorryAx.
The output is retained as a workflow artifact.
-/

#print axioms M311.Complexity.SAT.witness_checker_sound
#print axioms M311.Complexity.SAT.witness_checker_complete
#print axioms M311.Complexity.SAT.exhaustiveDecision_correct
#print axioms M311.Complexity.SAT.populationDecision_correct
#print axioms M311.Complexity.SAT.symbolicPopulation_nonempty_iff
#print axioms M311.Bitcoin.Entry11.stationary_state_is_seb_self_loop
#print axioms M311.Complexity.Progress.no_strict_nat_rank_for_current_seb

#print axioms M311.Complexity.SAT.population_step_wellFounded
#print axioms M311.Complexity.SAT.empty_remaining_is_unsat
#print axioms M311.Complexity.SAT.population_terminal_iff
#print axioms M311.Complexity.SAT.terminal_state_decides
#print axioms M311.Complexity.SAT.verified_assignment_is_live
#print axioms M311.Complexity.SAT.seb_coupled_nonterminal_has_step
#print axioms M311.Complexity.SAT.seb_coupled_population_progress
#print axioms M311.Complexity.SAT.seb_coupled_empty_population_is_unsat

#print axioms M311.Complexity.Progress.rank_relation_wellFounded
#print axioms M311.Complexity.Progress.descending_nat_chain_bound
#print axioms M311Core.BooleanStateEncoding.decode_encode
#print axioms M311Core.BooleanStateEncoding.encode_injective
#print axioms M311Core.BooleanStateEncoding.nonceSalt_round_trip
#print axioms M311Core.BooleanStateEncoding.coordinate_encode

#print axioms M311.Complexity.SAT.Scalable.decode_encode_assignment
#print axioms M311.Complexity.SAT.Scalable.encodeAssignment_injective
#print axioms M311.Complexity.SAT.RegisterBridge.registerSAT_iff_IsSAT
#print axioms M311.Complexity.SAT.RegisterBridge.registerUNSAT_iff_not_IsSAT
#print axioms M311.Complexity.Capacity.no_injective_fixed_register_encoding
#print axioms M311.Complexity.SAT.coupledPopulationRank_strictly_decreases
#print axioms M311.Complexity.SAT.seb_coupled_step_wellFounded
#print axioms M311.Complexity.SAT.no_infinite_seb_coupled_run

#print axioms M311.Spectral.quadraticForm_eq_eigenvalue_mul_normSq
#print axioms M311.Spectral.eigenvalue_mem_interval_of_quadratic_bounds
#print axioms M311.Spectral.certificate_sound

#print axioms M311.Geometry.IHO.incidenceMultiplicity_symmetric
#print axioms M311.Geometry.IHO.incidenceMultiplicity_bounds
#print axioms M311.Geometry.IHO.pluckerDot_symmetric
#print axioms M311.Geometry.IHO.ihoWeight_symmetric
#print axioms M311.Geometry.IHO.ihoWeight_nonnegative
#print axioms M311.Geometry.IHO.operatorEntry_symmetric
#print axioms M311.Geometry.IHO.operatorEntry_nonnegative
#print axioms M311.Geometry.IHO.operatorEntryReal_symmetric
#print axioms M311.Geometry.IHO.operatorEntryReal_nonnegative
#print axioms M311.Geometry.wedge_coordinates_satisfy_klein

#print axioms M311.Geometry.Resonance.resonantOperatorEntry_symmetric
#print axioms M311.Geometry.Resonance.resonantOperatorEntry_nonnegative
#print axioms M311.Geometry.Resonance.transition_preserves_admissibility
#print axioms M311.Geometry.Resonance.transition_preserves_positive_multiplier
