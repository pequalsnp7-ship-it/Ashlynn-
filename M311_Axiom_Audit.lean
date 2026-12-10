import M311_SAT_Witness_Verifier
import M311_Plucker_Klein
import M311_Bitcoin_Entry11_Frequency_IHO_SEB
import M311_SAT_Population_Bridge
import M311_SEB_NonProgress_Witness
import M311_NSIS_Composed_Progress_Kernel
import M311_SAT_Register_Bridge
import M311_Frequency_Plucker_Encoding
import M311_Integer_SEB_Plucker_Population
import M311_Lossless_Assignment_Grassmannian
import M311_Deterministic_Innovation
import M311_Unified_Boolean_Plucker_IHO_SEB
import M311_Boolean_Plucker_Noninjectivity

/-!
# Kernel dependency audit

These commands emit Lean's axiom dependencies for representative theorems.
The build log is the audit record. Standard Lean/Mathlib axioms, if present,
must be reported explicitly; this is not a claim of axiom-freedom.
-/

#print axioms M311.Complexity.SAT.witness_checker_sound
#print axioms M311.Geometry.pluckerEncode_klein
#print axioms M311.Bitcoin.Entry11.stationary_state_is_seb_self_loop
#print axioms M311.Complexity.SAT.verifierSelection_progress_and_preservation
#print axioms M311.Complexity.SAT.verifierSelection_candidate_idempotent
#print axioms M311.NSIS.Architecture.goal_reachable
#print axioms M311.Complexity.SAT.RegisterBridge.registerBankDecision_correct
#print axioms M311.Encoding.decodeFrequencyIHO_admissible
#print axioms M311.Encoding.unpack_pack_plucker
#print axioms M311.Encoding.pack_unpack_plucker
#print axioms M311.Encoding.packed_wedge_satisfies_klein
#print axioms M311.Encoding.packed_m311_wedge_satisfies_klein
#print axioms M311.Encoding.crossing_iff_integer_tick
#print axioms M311.Encoding.release_iff_integer_tick
#print axioms M311.Encoding.integerModeUpdate_matches_rational
#print axioms M311.Encoding.decode_integerSEBStep_is_SEBTransition
#print axioms M311.Encoding.integerSEBStep_strict_cycle
#print axioms M311.Complexity.SAT.pluckerCoupledStep_preserves_klein
#print axioms M311.Complexity.SAT.pluckerCoupledStep_preserves_witness
#print axioms M311.Complexity.SAT.pluckerCoupledStep_cycle_progress
#print axioms M311.Geometry.AssignmentCodec.decodeAssignment_encodeAssignment
#print axioms M311.Geometry.AssignmentCodec.encodeAssignment_injective
#print axioms M311.Geometry.AssignmentCodec.encodeAssignment_all_klein
#print axioms M311.Geometry.AssignmentCodec.decodeState_encodeState
#print axioms M311.Complexity.Innovation.probe_flips_scheduled_free
#print axioms M311.Complexity.Innovation.every_free_coordinate_changes
#print axioms M311.Complexity.Innovation.retained_probe_is_member
#print axioms M311.Complexity.Innovation.selected_probe_is_nonstationary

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
