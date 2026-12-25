import M311

/-!
# Complete current-source theorem axiom audit

Audits every theorem declaration in the imported M-311 source modules.
The companion Python checker enforces the allowlist and rejects missing reports.
This does not prove the open polynomial SAT obligations.
-/

#print axioms M311.Core.minkowski_metric_expansion
#print axioms M311.Bitcoin.Entry11.seb_cycle_monotone
#print axioms M311.Bitcoin.Entry11.seb_preserves_entry_admissible
#print axioms M311.Bitcoin.Entry11.seb_uses_crossing_and_hysteresis
#print axioms M311.Bitcoin.Entry11.release_threshold_exact
#print axioms M311.Bitcoin.Entry11.crossing_is_not_a_ceiling
#print axioms M311.Bitcoin.Entry11.multiplier_low_exact
#print axioms M311.Bitcoin.Entry11.multiplier_high_exact
#print axioms M311.Bitcoin.Entry11.consensus_requires_independent_hash_check
#print axioms M311.Bitcoin.Entry11.iho_reference_exact
#print axioms M311.Bitcoin.Entry11.iho_band_width_exact
#print axioms M311.Bitcoin.Entry11.iho_band_nonempty
#print axioms M311.Bitcoin.Entry11.hysteresis_gap_exact
#print axioms M311.Bitcoin.Entry11.release_below_crossing
#print axioms M311.Bitcoin.Entry11.nextMode_idempotent
#print axioms M311.Bitcoin.Entry11.seb_transition_iho_admissible
#print axioms M311.Bitcoin.Entry11.seb_transition_frequency_admissible
#print axioms M311.Bitcoin.Entry11.calibration_constants_exact
#print axioms M311.Bitcoin.Entry11.minkowski_value_preserved
#print axioms M311.Bitcoin.Entry11.controller_preserved_by_minkowski_stage
#print axioms M311.Bitcoin.Entry11.spectral_data_preserved_by_minkowski_stage
#print axioms M311.Bitcoin.Entry11.nsis_seb_preserves_cycle_order
#print axioms M311.Bitcoin.Entry11.nsis_seb_preserves_entry_admissibility
#print axioms M311.Bitcoin.Entry11.controller_admissibility_preserved_by_minkowski_stage
#print axioms M311.Geometry.decomposable_coordinates_obey_klein
#print axioms M311.Geometry.klein_relation_scale
#print axioms M311.Geometry.zero_on_klein
#print axioms M311.Geometry.basis12_on_klein
#print axioms Ashlynn.M311.Bitcoin.wordLE_length
#print axioms Ashlynn.M311.Bitcoin.serialize_length_80
#print axioms Ashlynn.M311.Bitcoin.version_encoding_is_little_endian
#print axioms Ashlynn.M311.Bitcoin.serialization_field_order
#print axioms M311.Complexity.SAT.evalClause_correct
#print axioms M311.Complexity.SAT.evalCNF_correct
#print axioms M311.Complexity.SAT.witness_checker_sound
#print axioms M311.Complexity.SAT.witness_checker_complete
#print axioms M311.Complexity.SAT.witness_checker_iff
#print axioms M311.Complexity.SAT.sat_has_semantic_witness
#print axioms M311.Complexity.SAT.semantic_witness_proves_sat
#print axioms M311.Complexity.SAT.exhaustiveDecision_correct
#print axioms M311.Complexity.SAT.exhaustiveDecision_no_iff
#print axioms M311.Complexity.SAT.assignment_space_cardinality
#print axioms M311.Complexity.SAT.exhaustive_candidate_count
#print axioms M311.Complexity.SAT.mem_verifiedPopulation
#print axioms M311.Complexity.SAT.verifiedPopulation_nonempty_iff
#print axioms M311.Complexity.SAT.populationDecision_correct
#print axioms M311.Complexity.SAT.universalPopulation_cardinality
#print axioms M311.Complexity.SAT.population_size_is_exponential
#print axioms M311.Complexity.SAT.mem_symbolicPopulation_iff
#print axioms M311.Complexity.SAT.mem_symbolicPopulation_iff_semantics
#print axioms M311.Complexity.SAT.symbolicPopulation_nonempty_iff
#print axioms M311.Complexity.SAT.symbolicPopulationDecision_correct
#print axioms M311.Complexity.SAT.symbolicPopulation_is_verifier_predicate
#print axioms M311.Complexity.Progress.rank_relation_wellFounded
#print axioms M311.Complexity.Progress.strict_progress_excludes_self_loop
#print axioms M311.Complexity.Progress.descending_nat_chain_bound
#print axioms M311.Bitcoin.Entry11.stationary_state_admissible
#print axioms M311.Bitcoin.Entry11.stationary_state_is_seb_self_loop
#print axioms M311.Bitcoin.Entry11.current_seb_does_not_force_strict_progress
#print axioms M311.Bitcoin.Entry11.current_seb_contract_has_no_progress_guarantee
#print axioms M311.Bitcoin.Entry11.no_strict_nat_rank_for_current_seb
