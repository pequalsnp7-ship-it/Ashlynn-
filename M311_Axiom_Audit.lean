import M311_SAT_Witness_Verifier
import M311_NSIS_ThreeOutcome_Protocol
import M311_SAT_Model_Count
import M311_SAT_Canonical_Count_Bridge
import M311_Plucker_Klein
import M311_Bitcoin_Entry11_Frequency_IHO_SEB
import M311_SAT_Population_Bridge
import M311_SEB_NonProgress_Witness
import M311_NSIS_Composed_Progress_Kernel
import M311_SAT_Register_Bridge
import M311_Frequency_Plucker_Encoding
import M311_Coupled_Frequency_IHO_Plucker_Invariant
import M311_Integer_SEB_Plucker_Population
import M311_Lossless_Assignment_Grassmannian
import M311_Deterministic_Innovation
import M311_Unified_Boolean_Plucker_IHO_SEB
import M311_Resonant_Plucker_IHO_Population
import M311_Boolean_Plucker_Noninjectivity
import M311_Bitcoin_Nonce_Coverage
import M311_Global_Reachability_Obstruction
import M311_Coordinated_Resonance_Escape
import M311_Bounded_Pair_Resonance
import M311_Pair_Resonance_Obstruction
import M311_Bounded_Triple_Resonance
import M311_Potential_Bounded_Progress
import M311_Polynomial_Potential_Bound
import M311_Input_Derived_Population_Capacity
import M311_Input_Polynomial_Complexity_Audit
import M311_Boolean_Statewide_Response
import M311_CNF_Population_Response_Aggregation
import M311_Global_Escape_Existence
import M311_Global_Energy_Invariant
import M311_Population_Spectral_SEB
import M311_HTopo_Alignment
import M311_HTopo_Population_Alignment
import M311_Bitcoin_SHA256d_KAT

/-!
# M-311 E1 theorem-root kernel dependency audit

Lean's kernel checks each imported declaration during elaboration. These
commands expose the transitive axiom dependencies of the named theorem roots.
The CI workflow runs this file with --trust=0 and rejects any sorryAx result.
Standard Lean/Mathlib axioms are reported, not hidden or mislabeled as
project-specific axioms.

Scope: this audit verifies the listed theorem roots and their dependencies.
It does not turn semantic equivalence into an efficient search algorithm,
and it does not prove SAT reachability or polynomial complexity.
-/

-- Ashlynn NSIS three-outcome evidence protocol.
#print axioms M311.Complexity.SAT.NSISProtocol.report_sat_sound
#print axioms M311.Complexity.SAT.NSISProtocol.report_unsat_sound
#print axioms M311.Complexity.SAT.NSISProtocol.no_evidence_is_unresolved
#print axioms M311.Complexity.SAT.NSISProtocol.unresolved_ne_unsat

-- Independent SAT witness checker.
#print axioms M311.Complexity.SAT.evalClause_correct
#print axioms M311.Complexity.SAT.evalCNF_correct
#print axioms M311.Complexity.SAT.witness_checker_sound
#print axioms M311.Complexity.SAT.witness_checker_complete

-- E1: M-311 register encoding and SAT/UNSAT semantic bridge.
#print axioms M311.Complexity.SAT.Scalable.decode_encode_assignment
#print axioms M311.Complexity.SAT.Scalable.encodeAssignment_injective
#print axioms M311.Complexity.SAT.Scalable.register_word_width_is_311
#print axioms M311.Complexity.SAT.RegisterBridge.check_encoded_assignment
#print axioms M311.Complexity.SAT.RegisterBridge.registerSAT_iff_IsSAT
#print axioms M311.Complexity.SAT.RegisterBridge.registerUNSAT_iff_not_IsSAT
#print axioms M311.Complexity.SAT.RegisterBridge.registerBankDecision_correct
#print axioms M311.Complexity.SAT.RegisterBridge.registerBankDecision_no_iff

-- Integer Channel 37 / IHO and Pluecker serialization.
#print axioms M311.Encoding.decodeFrequencyIHO_admissible
#print axioms M311.Encoding.unpack_pack_plucker
#print axioms M311.Encoding.pack_unpack_plucker
#print axioms M311.Encoding.packed_wedge_satisfies_klein
#print axioms M311.Encoding.crossing_iff_integer_tick
#print axioms M311.Encoding.release_iff_integer_tick
#print axioms M311.Encoding.integerModeUpdate_matches_rational
#print axioms M311.Encoding.decode_integerSEBStep_is_SEBTransition
#print axioms M311.Encoding.integerSEBStep_strict_cycle
#print axioms M311.Complexity.SAT.pluckerCoupledStep_preserves_klein
#print axioms M311.Complexity.SAT.pluckerCoupledStep_preserves_witness
#print axioms M311.Complexity.SAT.pluckerCoupledStep_cycle_progress

-- Direct Gr(2,4), residue-ring, and unified frequency/IHO/Pluecker roots.
#print axioms M311.Geometry.pluckerEncode_klein
#print axioms M311.Geometry.pluckerEncodeM311_klein
#print axioms M311.Encoding.packed_m311_wedge_satisfies_klein
#print axioms M311.Unified.resonantStepAt_plucker_klein
#print axioms M311.Unified.resonantStepAt_cycle_progress
#print axioms M311.Unified.resonantStepAt_frequency_SEB
#print axioms M311.Unified.coordinate_score_uses_plucker
#print axioms M311.Unified.maximal_coordinate_dominates

-- Direct frequency/IHO/Plucker coupled-state kernel roots.
#print axioms M311.Encoding.coupledTick_controller_admissible
#print axioms M311.Encoding.coupledTick_preserves_invariant
#print axioms M311.Encoding.coupledTick_decodes_admissible
#print axioms M311.Encoding.pack_plucker_preserves_klein
#print axioms M311.Encoding.unpack_pack_plucker
#print axioms M311.Encoding.pack_unpack_plucker

-- Lossless Grassmannian assignment codec and deterministic innovation.
#print axioms M311.Geometry.AssignmentCodec.decodeAssignment_encodeAssignment
#print axioms M311.Geometry.AssignmentCodec.encodeAssignment_injective
#print axioms M311.Geometry.AssignmentCodec.encodeAssignment_all_klein
#print axioms M311.Geometry.AssignmentCodec.decodeState_encodeState
#print axioms M311.Complexity.Innovation.probe_flips_scheduled_free
#print axioms M311.Complexity.Innovation.every_free_coordinate_changes
#print axioms M311.Complexity.Innovation.retained_probe_is_member
#print axioms M311.Complexity.Innovation.selected_probe_is_nonstationary

-- Existing controller, progress, and unified invariant roots.
#print axioms M311.Bitcoin.Entry11.stationary_state_is_seb_self_loop
#print axioms M311.Complexity.SAT.verifierSelection_progress_and_preservation
#print axioms M311.Complexity.SAT.verifierSelection_candidate_idempotent
#print axioms M311.NSIS.Architecture.goal_reachable

#print axioms M311.Bitcoin.Entry11.seb_crossing_point_engages
#print axioms M311.Bitcoin.Entry11.seb_release_equality_holds
#print axioms M311.Bitcoin.Entry11.seb_release_below_boundary
#print axioms M311.Bitcoin.Entry11.seb_hysteresis_band_holds

#print axioms M311.Unified.boolean_projection_satisfies_klein
#print axioms M311.Unified.step_membership
#print axioms M311.Unified.step_survivors_verified
#print axioms M311.Unified.step_preserves_existing_witness
#print axioms M311.Unified.step_frequency_is_SEBTransition
#print axioms M311.Unified.step_cycle_advances
#print axioms M311.Unified.step_preserves_unified_invariant
#print axioms M311.Unified.acceptance_requires_boolean_verification
#print axioms M311.Unified.boolean_plucker_projection_not_injective

-- Bitcoin nonce scheduling coverage: no skipped nonce in the lane/position model.
#print axioms Ashlynn.M311.BitcoinCoverage.lane_is_valid
#print axioms Ashlynn.M311.BitcoinCoverage.lane_reconstructs_nonce
#print axioms Ashlynn.M311.BitcoinCoverage.lane_position_injective
#print axioms Ashlynn.M311.BitcoinCoverage.rotated_worker_is_valid
#print axioms Ashlynn.M311.BitcoinCoverage.every_lane_has_nonce

-- Input-derived polynomial rank and concrete fixed-point iteration bound.
#print axioms M311.Complexity.InputPolynomialAudit.informationLagrangian_input_polynomial_bound
#print axioms M311.Complexity.InputPolynomialAudit.accepted_moves_input_polynomial_bound
#print axioms M311.Complexity.InputPolynomialAudit.exact_controller_accepted_moves_input_polynomial_bound
#print axioms M311.Complexity.InputPolynomialAudit.exact_controller_total_steps_to_fixed_point_input_polynomial_bound
#print axioms M311.Complexity.InputPolynomialAudit.literal_occurrences_le_three_mul_clause_count
#print axioms M311.Complexity.InputPolynomialAudit.scan_rank_envelope_is_input_polynomial

-- Actual transition audit: finite local descent and the explicit SAT trap.
#print axioms M311.Complexity.SAT.PotentialBound.exact_controller_reaches_fixed_point_bounded
#print axioms M311.Complexity.SAT.GlobalReachabilityAudit.witnessFormula_is_sat
#print axioms M311.Complexity.SAT.GlobalReachabilityAudit.positive_energy_sat_trap
#print axioms M311.Complexity.SAT.GlobalReachabilityAudit.coordinated_resonance_escapes_trap
#print axioms M311.Complexity.SAT.GlobalReachabilityAudit.current_controller_not_globally_reachable

-- Boolean-linked exact response and global energy invariant roots.
#print axioms M311.GlobalResponse.literal_false_indicator_after_toggle
#print axioms M311.GlobalResponse.clause_violation_indicator_eq
#print axioms M311.GlobalResponse.three_literal_clause_response_is_boolean_delta
#print axioms M311.GlobalResponse.cnf_response_eq_total_violation_delta
#print axioms M311.GlobalResponse.population_response_eq_total_violation_delta
#print axioms M311.CoupledPopulation.secondaryPotential_le
#print axioms M311.CoupledPopulation.secondary_bound_lt_scale
#print axioms M311.CoupledPopulation.informationLagrangian_eq_primary_add_secondary
#print axioms M311.CoupledPopulation.booleanEnergy_monotone_of_informationLagrangian_monotone
#print axioms M311.CoupledPopulation.exactCoupledStep_booleanEnergy_nonincreasing

-- Global escape existence bridge (witness-dependent, not a selector).
#print axioms M311.GlobalResponse.applyDirection_directionToward
#print axioms M311.GlobalResponse.cnf_response_toward_target
#print axioms M311.GlobalResponse.target_direction_strictly_improves
#print axioms M311.GlobalResponse.global_escape_exists_of_sat
#print axioms M311.GlobalResponse.global_escape_response_exact

-- Derived polynomial potential and accepted-transition theorem roots.
#print axioms M311.CoupledPopulation.memberViolationEnergy_le
#print axioms M311.CoupledPopulation.booleanEnergy_le
#print axioms M311.CoupledPopulation.sebCorrelation_le
#print axioms M311.CoupledPopulation.informationDiversity_le
#print axioms M311.CoupledPopulation.informationLagrangian_polynomial_bound
#print axioms M311.CoupledPopulation.strict_descent_steps_le
#print axioms M311.CoupledPopulation.accepted_transition_count_le
#print axioms M311.CoupledPopulation.accepted_transition_count_polynomial_bound
#print axioms M311.CoupledPopulation.exactCoupledStep_nonincreasing
#print axioms M311.CoupledPopulation.exact_controller_accepted_moves_polynomial_bound
#print axioms M311.CoupledPopulation.exact_controller_fixed_point_polynomial_bound

-- Team 7: coordinated resonance escape from the certified SAT trap.
#print axioms M311.Complexity.SAT.CoordinatedResonance.coordinated_move_reaches_zero_energy
#print axioms M311.Complexity.SAT.CoordinatedResonance.coordinated_move_strictly_lowers_lagrangian
#print axioms M311.Complexity.SAT.CoordinatedResonance.coordinated_move_is_admissible
#print axioms M311.Complexity.SAT.CoordinatedResonance.local_vs_coordinated


-- Input-derived population capacity: exact finite representation counts.
#print axioms M311.Complexity.InputCapacity.population_slot_count
#print axioms M311.Complexity.InputCapacity.assignment_cardinality
#print axioms M311.Complexity.InputCapacity.clause_focus_cardinality
#print axioms M311.Complexity.InputCapacity.phase_cardinality
#print axioms M311.Complexity.InputCapacity.individual_cardinality
#print axioms M311.Complexity.InputCapacity.population_configuration_cardinality
#print axioms M311.Complexity.InputCapacity.capacity_is_input_derived
#print axioms M311.Complexity.InputCapacity.transition_preserves_capacity

-- Bounded pair-resonance candidate family and regression roots.
#print axioms M311.CoupledPopulation.allPairSlots_length
#print axioms M311.CoupledPopulation.candidatePairMoves_length_le
#print axioms M311.CoupledPopulation.admissiblePairMoves_length_le
#print axioms M311.CoupledPopulation.pairCoupledStep_decreases
#print axioms M311.CoupledPopulation.pairCoupledStep_nonincreasing
#print axioms M311.CoupledPopulation.pairCoupledStep_drop_of_ne
#print axioms M311.CoupledPopulation.pairCoupledStep_reaches_fixed_point_bounded
#print axioms M311.CoupledPopulation.pairCoupledStep_eq_self_iff_pairStationary
#print axioms M311.CoupledPopulation.pairCoupledOrbit_reaches_pairStationary
#print axioms M311.Complexity.SAT.PairReachabilityAudit.pairTrapFormula_is_sat
#print axioms M311.Complexity.SAT.PairReachabilityAudit.pairTrap_positive_energy
#print axioms M311.Complexity.SAT.PairReachabilityAudit.pair_controller_not_globally_reachable
#print axioms M311.Complexity.InputPolynomialAudit.pair_controller_total_steps_to_pair_stationarity_input_polynomial_bound


-- Bounded triple-resonance candidate family and pair-stationary regression.
#print axioms M311.CoupledPopulation.allTripleSlots_length
#print axioms M311.CoupledPopulation.candidateTripleMoves_length_le
#print axioms M311.CoupledPopulation.admissibleTripleMoves_length_le
#print axioms M311.Complexity.SAT.TripleResonanceRegression.no_pair_descent_at_regression_state
#print axioms M311.Complexity.SAT.TripleResonanceRegression.pair_stationary_positive_energy
#print axioms M311.Complexity.SAT.TripleResonanceRegression.triple_escape_reaches_satisfying_assignment
#print axioms M311.Complexity.SAT.TripleResonanceRegression.triple_escape_zero_energy
#print axioms M311.Complexity.SAT.TripleResonanceRegression.triple_escape_strictly_lowers_lagrangian
#print axioms M311.Complexity.SAT.TripleResonanceRegression.triple_escape_is_candidate
#print axioms M311.Complexity.SAT.TripleResonanceRegression.triple_escape_is_admissible


-- Ashlynn NSIS closure additions: exact Boolean response and global energy.
#print axioms M311.GlobalResponse.literal_false_indicator_after_toggle
#print axioms M311.GlobalResponse.clause_violation_indicator_eq
#print axioms M311.GlobalResponse.three_literal_clause_response_is_boolean_delta
#print axioms M311.GlobalResponse.cnf_response_eq_total_violation_delta
#print axioms M311.GlobalResponse.population_response_eq_total_violation_delta
#print axioms M311.CoupledPopulation.secondaryPotential_le
#print axioms M311.CoupledPopulation.secondary_bound_lt_scale
#print axioms M311.CoupledPopulation.booleanEnergy_monotone_of_informationLagrangian_monotone
#print axioms M311.CoupledPopulation.exactCoupledStep_booleanEnergy_nonincreasing

-- Exact spectral decomposition and population participation roots.
#print axioms M311.PopulationSpectrum.consensus_eigen_equation
#print axioms M311.PopulationSpectrum.transverse_eigen_equation
#print axioms M311.PopulationSpectrum.coordinate_decomposition
#print axioms M311.PopulationSpectrum.centered_sum_zero


-- Exact model-count interface: semantic SAT/UNSAT and count bound.
#print axioms M311.Complexity.SAT.modelCount_pos_iff_IsSAT
#print axioms M311.Complexity.SAT.modelCount_eq_zero_iff_not_IsSAT
#print axioms M311.Complexity.SAT.modelCount_le_assignment_count
#print axioms M311.Complexity.SAT.modelCount_positive_yields_witness
#print axioms M311.Complexity.SAT.modelCount_zero_proves_unsat

-- Canonical finite-set normalization and exact count-preservation roots.
#print axioms M311.Complexity.SAT.Canonical.evalClause_normalize
#print axioms M311.Complexity.SAT.Canonical.evalCNF_normalize
#print axioms M311.Complexity.SAT.Canonical.modelCount_normalize


-- Ashlynn NSIS: exact H_topo architecture and population-alignment roots.
#print axioms M311.Alignment.consensusAlignmentScore_zero_degenerate
#print axioms M311.Alignment.consensusAlignmentScore_exact
#print axioms M311.Alignment.population_meets_iff
#print axioms M311.Alignment.population_alignment_margin
#print axioms M311.Alignment.consensusAlignmentNumerator
#print axioms M311.Alignment.consensusAlignmentScore
#print axioms M311.Alignment.h_topo_positive
#print axioms M311.Alignment.h_topo_below_one
#print axioms M311.Alignment.h_topo_decimal_identity
#print axioms M311.Alignment.meets_iff_nonnegative_margin
#print axioms M311.Alignment.h_topo_exact
#print axioms M311.Alignment.meets_monotone

-- Deterministic triple-resonance controller and input-polynomial fixed-point bound.
#print axioms M311.CoupledPopulation.tripleCoupledStep_decreases
#print axioms M311.CoupledPopulation.tripleCoupledStep_nonincreasing
#print axioms M311.CoupledPopulation.tripleCoupledStep_drop_of_ne
#print axioms M311.CoupledPopulation.tripleCoupledStep_reaches_fixed_point_bounded
#print axioms M311.Complexity.InputPolynomialAudit.triple_controller_total_steps_to_fixed_point_input_polynomial_bound


-- Bitcoin SHA-256d known-answer roots. These are included explicitly so
-- the independent FIPS and genesis-header checks are covered by the same
-- --trust=0 transitive axiom audit as the M-311 roots.
#print axioms M311.Bitcoin.SHA256d.KAT.sha256_empty_known_answer
#print axioms M311.Bitcoin.SHA256d.KAT.genesis_header_sha256d_known_answer
#print axioms M311.Bitcoin.SHA256d.KAT.genesis_digest_uses_consensus_little_endian_value
#print axioms M311.Bitcoin.SHA256d.KAT.genesis_header_serialization_matches_wire_bytes
