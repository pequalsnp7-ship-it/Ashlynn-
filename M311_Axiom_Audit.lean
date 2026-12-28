import M311

/-!
# Exported theorem axiom audit

This file asks Lean to print the axioms used by the principal SAT,
population, progress-contract, and SEB counterexample theorems.
The CI log is the evidence record; a successful build without this file
being executed is not an axiom audit.
-/

#print axioms M311.Complexity.SAT.witness_checker_iff
#print axioms M311.Complexity.SAT.exhaustiveDecision_correct
#print axioms M311.Complexity.SAT.populationDecision_correct
#print axioms M311.Complexity.SAT.symbolicPopulationDecision_correct
#print axioms M311.Complexity.SAT.initialRep_exact
#print axioms M311.Complexity.SAT.repStep_preserves_exactness
#print axioms M311.Complexity.SAT.repStep_progress
#print axioms M311.Complexity.SAT.repStep_remaining_decreases
#print axioms M311.Complexity.SAT.repRun_reaches_terminal
#print axioms M311.Complexity.SAT.decode_complete
#print axioms M311.Complexity.SAT.initialRep_run_exact
#print axioms M311.Complexity.SAT.initialRep_run_bitCost_quadratic
#print axioms M311.Complexity.SAT.verifyCandidate_sound
#print axioms M311.Complexity.SAT.step64_verified_answer_sound
#print axioms M311.Complexity.SAT.step64_readout_deterministic
#print axioms Ashlynn3SATRotorBridgeChannel37.verify_sound
#print axioms Ashlynn3SATRotorBridgeChannel37.readout64_channel37_verified_sound
#print axioms M311.Complexity.Progress.rank_relation_wellFounded
#print axioms M311.Complexity.Progress.strict_progress_excludes_self_loop
#print axioms M311.Bitcoin.Entry11.stationary_state_is_seb_self_loop
#print axioms M311.Bitcoin.Entry11.current_seb_does_not_force_strict_progress
#print axioms M311.Bitcoin.Entry11.no_strict_nat_rank_for_current_seb

#print axioms M311.Complexity.SAT.finiteWitnessP010_accepted
#print axioms M311.Complexity.SAT.finiteWitnessP010_satisfies
#print axioms M311.Complexity.SAT.finiteWitnessFixture_isSAT

#print axioms M311.Complexity.SAT.tinySatWitnessP110_accepted
#print axioms M311.Complexity.SAT.tinySatWitnessP110_satisfies
#print axioms M311.Complexity.SAT.tinySatFixture_isSAT
#print axioms M311.Complexity.Rotor.cayley_parameter_exact
#print axioms M311.Complexity.Rotor.stable_mode_is_1787_over_2000
#print axioms M311.Complexity.Rotor.unstable_mode_is_2000_over_1787
#print axioms M311.Complexity.Rotor.stable_unstable_modes_reciprocal
#print axioms M311.Complexity.Rotor.ihoVectorField_stable_eigenvector
#print axioms M311.Complexity.Rotor.ihoVectorField_unstable_eigenvector
#print axioms M311.Complexity.Rotor.frequency_step_calibration

#print axioms Ashlynn3SATCanonicalBridge.evalLiteral_agrees
#print axioms Ashlynn3SATCanonicalBridge.evalClause_agrees
#print axioms Ashlynn3SATCanonicalBridge.evalFormula_agrees
#print axioms Ashlynn3SATCanonicalBridge.verifier_agrees_with_canonical_checker
#print axioms Ashlynn3SATCanonicalBridge.channel37_readout_is_canonical_sat_witness

#print axioms M311.Complexity.SAT.opposite_literals_conflict
#print axioms M311.Complexity.SAT.resolveClause_sound
#print axioms M311.Complexity.SAT.resolutionProof_sound
#print axioms M311.Complexity.SAT.resolution_refutation_proves_unsat
#print axioms M311.Complexity.SAT.unitContradictionRefutation

#print axioms M311.Complexity.SAT.NSISExecution.assignmentTransition_preserves_forced
#print axioms M311.Complexity.SAT.NSISExecution.every_free_coordinate_is_scheduled
#print axioms M311.Complexity.SAT.NSISExecution.integrated_innovation_flips_scheduled_coordinate
#print axioms M311.Complexity.SAT.NSISExecution.integrated_innovation_preserves_fixed_coordinates

#print axioms M311.Complexity.SAT.NSISPopulation.eliteStep_retains_each_elite
#print axioms M311.Complexity.SAT.NSISPopulation.eliteStep_dominates
#print axioms M311.Complexity.SAT.NSISPopulation.dominates_trans
#print axioms M311.Complexity.SAT.NSISPopulation.dominates_refl
#print axioms M311.Complexity.SAT.NSISPopulation.all_lanes_preserve_fitness
#print axioms M311.Complexity.SAT.NSISPopulation.lane_best_never_regresses
#print axioms M311.Complexity.SAT.NSISPopulation.lane_elite_preserves_lane_maximum

#print axioms M311.Complexity.SAT.NSISPopulation.innovationStep_injects_probe
#print axioms M311.Complexity.SAT.NSISPopulation.innovationStep_flips_scheduled_coordinate
#print axioms M311.Complexity.SAT.NSISPopulation.innovation_cycle_covers_each_free_coordinate
#print axioms M311.Complexity.SAT.NSISPopulation.innovationStep_dominates
#print axioms M311.Complexity.SAT.NSISPopulation.filter_length_le
#print axioms M311.Complexity.SAT.NSISPopulation.filter_eq_self_of_forall
#print axioms M311.Complexity.SAT.NSISPopulation.filter_length_eq_length_implies_forall
#print axioms M311.Complexity.SAT.NSISPopulation.clauseFitness_eq_length_iff
#print axioms M311.Complexity.SAT.NSISPopulation.clauseFitness_le_clause_count
#print axioms M311.Complexity.SAT.NSISPopulation.elite_preserves_verified_witness
#print axioms M311.Complexity.SAT.NSISPopulation.verified_witness_survives_elite_generation

#print axioms Telemetry.V7.Channel37.channel_ratio_exact
#print axioms Telemetry.V7.Channel37.channel37_det
#print axioms Telemetry.V7.Channel37.channel37_preserves_nonce
#print axioms Telemetry.V7.Channel37.calibration_constants_reused
#print axioms Telemetry.V7.Verification.independent_check_bridge
#print axioms Telemetry.V7.Verification.emitted_candidate_nonce

-- Bitcoin SHA-256d bridge: kernel-reducible SHA core and genesis known-answer.
#print axioms LeanSha256.hash_size_eq_32
#print axioms Ashlynn.M311.Bitcoin.sha256d_digest_size
#print axioms Ashlynn.M311.Bitcoin.genesis_header_serializes_to_80_bytes
#print axioms Ashlynn.M311.Bitcoin.genesis_sha256d_exact

#print axioms Ashlynn.M311.Bitcoin.genesis_compact_target_exact
#print axioms Ashlynn.M311.Bitcoin.genesis_compact_target_valid
#print axioms Ashlynn.M311.Bitcoin.genesis_hash_below_compact_target
#print axioms Ashlynn.M311.Bitcoin.genesis_valid_proof_of_work
#print axioms Ashlynn.M311.Bitcoin.genesis_valid_mainnet_proof_of_work
#print axioms Ashlynn.M311.Bitcoin.checkMainnetProofOfWork_sound
#print axioms Ashlynn.M311.Bitcoin.checkMainnetProofOfWork_complete
#print axioms Ashlynn.M311.Bitcoin.headerWithM311Nonce_preserves_candidate_nonce
#print axioms Ashlynn.M311.Bitcoin.checkM311BitcoinCandidate_sound
#print axioms Ashlynn.M311.Bitcoin.checkM311BitcoinCandidate_complete
#print axioms Ashlynn.M311.Bitcoin.checkM311TransactionCandidate_sound
#print axioms Ashlynn.M311.Bitcoin.checkM311TransactionCandidate_complete
#print axioms Ashlynn.M311.Bitcoin.headerWithM311Transactions_merkle_root
#print axioms Ashlynn.M311.Bitcoin.headerWithM311Transactions_nonce
#print axioms Ashlynn.M311.Bitcoin.checkM311RawTransactionCandidate_sound
#print axioms Ashlynn.M311.Bitcoin.checkM311RawTransactionCandidate_complete
#print axioms Ashlynn.M311.Bitcoin.rawTransactionId_exact
#print axioms Telemetry.V7.Verification.emitted_candidate_payload
#print axioms Telemetry.V7.Verification.emitted_candidate_payload_nonce
#print axioms Ashlynn.M311.Bitcoin.genesis_coinbase_candidate_header_exact
#print axioms Ashlynn.M311.Bitcoin.genesis_coinbase_raw_candidate_valid
#print axioms Ashlynn.M311.Bitcoin.genesis_coinbase_raw_candidate_accepted
#print axioms Ashlynn.M311.Bitcoin.compactSize_one
#print axioms Ashlynn.M311.Bitcoin.compactSize_253
#print axioms Ashlynn.M311.Bitcoin.compactSize_65535
#print axioms Ashlynn.M311.Bitcoin.compactSize_65536
#print axioms Ashlynn.M311.Bitcoin.compactSize_4294967296

-- Transaction-section parser and production M-311 output adapter.
#print axioms Ashlynn.M311.Bitcoin.compactSize_parser_rejects_empty
#print axioms Ashlynn.M311.Bitcoin.compactSize_parser_one
#print axioms Ashlynn.M311.Bitcoin.checkParsedM311RawTransactionCandidate_sound
#print axioms Ashlynn.M311.Bitcoin.checkParsedM311RawTransactionCandidate_complete
#print axioms Ashlynn.M311.Bitcoin.emitM311RawTransactionCandidate_nonce
#print axioms Ashlynn.M311.Bitcoin.emitM311RawTransactionCandidate_payload

-- Full structural Bitcoin transaction parser and stream verifier.
#print axioms Ashlynn.M311.Bitcoin.checkM311TransactionStreamCandidate_sound
#print axioms Ashlynn.M311.Bitcoin.checkM311TransactionStreamCandidate_complete
#print axioms Ashlynn.M311.Bitcoin.minimalLegacyTransaction_parses
#print axioms Ashlynn.M311.Bitcoin.minimalLegacyBundle_parses
#print axioms Ashlynn.M311.Bitcoin.truncatedLegacyTransaction_rejected
#print axioms Ashlynn.M311.Bitcoin.compactSize_parser_rejects_noncanonical_fd
#print axioms Ashlynn.M311.Bitcoin.compactSize_parser_253
#print axioms Ashlynn.M311.Bitcoin.compactSize_parser_65536
#print axioms Ashlynn.M311.Bitcoin.transactionBundle_rejects_trailing

-- SegWit structural parser and direct M-311 telemetry output adapter.
#print axioms Ashlynn.M311.Bitcoin.minimalSegwitTransaction_parses
#print axioms Ashlynn.M311.Bitcoin.minimalSegwitBundle_parses
#print axioms Ashlynn.M311.Bitcoin.superfluousWitnessTransaction_rejected
#print axioms Ashlynn.M311.Bitcoin.emitM311TransactionStreamCandidate_nonce
#print axioms Ashlynn.M311.Bitcoin.emitM311TransactionStreamCandidate_payload
#print axioms Ashlynn.M311.Bitcoin.checkEmittedM311TransactionStream_sound

-- Witness-stripped txid correctness: legacy and SegWit byte-level fixtures.
#print axioms Ashlynn.M311.Bitcoin.minimalSegwitTransaction_txid_preimage
#print axioms Ashlynn.M311.Bitcoin.minimalLegacyTransaction_txid_preimage
#print axioms Ashlynn.M311.Bitcoin.minimalSegwitBundle_details_parse
#print axioms Ashlynn.M311.Bitcoin.checkM311ParsedTransactionCandidate_sound
#print axioms Ashlynn.M311.Bitcoin.checkM311ParsedTransactionCandidate_complete
#print axioms Ashlynn.M311.Bitcoin.checkM311TransactionStreamCandidate_sound
#print axioms Ashlynn.M311.Bitcoin.checkM311TransactionStreamCandidate_complete
#print axioms Ashlynn.M311.Bitcoin.checkEmittedM311TransactionStream_sound

#print axioms Ashlynn.M311.Bitcoin.minimalSegwitTransaction_txid_exact
#print axioms Ashlynn.M311.Bitcoin.minimalSegwitTransaction_wtxid_exact

#print axioms Ashlynn.M311.Bitcoin.compactSize_parser_rejects_truncated_fd
#print axioms Ashlynn.M311.Bitcoin.compactSize_parser_rejects_truncated_fe
#print axioms Ashlynn.M311.Bitcoin.compactSize_parser_rejects_truncated_ff
#print axioms Ashlynn.M311.Bitcoin.compactSize_parser_rejects_noncanonical_fe
#print axioms Ashlynn.M311.Bitcoin.compactSize_parser_rejects_noncanonical_ff
#print axioms Ashlynn.M311.Bitcoin.unknownSegwitFlag_rejected

-- Mixed legacy/SegWit stream and actual genesis stream end-to-end acceptance.
#print axioms Ashlynn.M311.Bitcoin.mixedLegacySegwitBundle_details_parse
#print axioms Ashlynn.M311.Bitcoin.genesisCoinbaseBundle_details_parse
#print axioms Ashlynn.M311.Bitcoin.genesisCoinbaseParsedCandidate_valid
#print axioms Ashlynn.M311.Bitcoin.genesisCoinbaseStreamCandidate_accepted

-- Guard against the legacy raw-byte path misclassifying SegWit wtxids as txids.
#print axioms Ashlynn.M311.Bitcoin.minimalSegwit_isSegWitWireTransaction
#print axioms Ashlynn.M311.Bitcoin.legacyRawBridge_rejects_segwit_wire
