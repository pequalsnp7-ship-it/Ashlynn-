import M311

/-!
# M-311 theorem-root axiom audit

These commands make the trusted dependencies of principal formal results
visible in the Lean build log. Foundational Lean axioms must be distinguished
from prohibited placeholders such as sorryAx. This report is not a proof of
SAT reachability or polynomial complexity.
-/

#print axioms M311.Core.minkowski_metric_expansion
#print axioms M311.Bitcoin.Entry11.release_threshold_exact
#print axioms M311.Bitcoin.Entry11.seb_cycle_monotone
#print axioms M311.Bitcoin.Entry11.current_seb_does_not_force_strict_progress
#print axioms M311.Geometry.klein_relation_scale
#print axioms M311Core.BooleanStateEncoding.decode_encode
#print axioms M311Core.BooleanStateEncoding.encode_injective
#print axioms M311Core.BooleanStateEncoding.nonceSalt_round_trip
#print axioms M311.Complexity.SAT.witness_checker_sound
#print axioms M311.Complexity.SAT.witness_checker_complete
#print axioms M311.Complexity.SAT.exhaustiveDecision_correct
#print axioms M311.Complexity.SAT.populationDecision_correct
#print axioms M311.Complexity.SAT.symbolicPopulationDecision_correct
#print axioms M311.Complexity.Progress.rank_relation_wellFounded
#print axioms M311.Complexity.Progress.descending_nat_chain_bound

#print axioms M311.Complexity.SAT.population_step_wellFounded
#print axioms M311.Complexity.SAT.empty_remaining_is_unsat
#print axioms M311.Complexity.SAT.population_terminal_iff
#print axioms M311.Complexity.SAT.terminal_state_decides
#print axioms M311.Complexity.SAT.verified_assignment_is_live
#print axioms M311.Complexity.SAT.seb_coupled_nonterminal_has_step
#print axioms M311.Complexity.SAT.seb_coupled_population_progress
#print axioms M311.Complexity.SAT.seb_coupled_empty_population_is_unsat
#print axioms M311.Bitcoin.Entry11.no_global_strict_progress_rank_for_current_seb
#print axioms M311Core.BooleanStateEncoding.coordinate_encode
