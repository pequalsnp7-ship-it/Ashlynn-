-- Scratch-only axiom audit. Do not import this file from M311.lean or any library root.
-- Run through scripts/audit-m311-certificate.sh from the repository root.
import M311_SAT_3Var_Canonical_Bridge
import M311_SAT_Resolution_Certificate
import M311_SAT_NSIS_Execution_Invariants
import M311_SAT_NSIS_Population_Invariant
import M311_SAT_IHO_Cayley
import M311_IHO_Frequency_Plucker
import M311_Plucker_Frame_Action
import M311_IHO_Cayley_Gr24

/-!
The authoritative Gmail master certificate and companion contract sources
are not yet present in this branch. These checks cover the currently
integrated theorem roots without inventing names for the missing certificate.
When the source is recovered, add its imports and exact exported theorem names
here. The gate rejects an empty or malformed axiom report.
-/

-- Canonical Boolean semantics bridge.
#print axioms Ashlynn3SATCanonicalBridge.evalLiteral_agrees
#print axioms Ashlynn3SATCanonicalBridge.evalClause_agrees
#print axioms Ashlynn3SATCanonicalBridge.evalFormula_agrees
#print axioms Ashlynn3SATCanonicalBridge.verifier_agrees_with_canonical_checker
#print axioms Ashlynn3SATCanonicalBridge.channel37_readout_is_canonical_sat_witness

-- Independent UNSAT resolution-certificate soundness.
#print axioms M311.Complexity.SAT.opposite_literals_conflict
#print axioms M311.Complexity.SAT.resolveClause_sound
#print axioms M311.Complexity.SAT.resolutionProof_sound
#print axioms M311.Complexity.SAT.resolution_refutation_proves_unsat
#print axioms M311.Complexity.SAT.unitContradictionRefutation

-- 1000-lane partition and deterministic coordinate-innovation contracts.
#print axioms M311.Complexity.SAT.NSISExecution.logical_lane_partition_exact
#print axioms M311.Complexity.SAT.NSISExecution.lane_block_has_exact_size
#print axioms M311.Complexity.SAT.NSISExecution.last_lane_ends_at_namespace_limit
#print axioms M311.Complexity.SAT.NSISExecution.every_logical_agent_has_a_lane
#print axioms M311.Complexity.SAT.NSISExecution.assignmentTransition_preserves_forced
#print axioms M311.Complexity.SAT.NSISExecution.every_free_coordinate_is_scheduled
#print axioms M311.Complexity.SAT.NSISExecution.integrated_innovation_flips_scheduled_coordinate
#print axioms M311.Complexity.SAT.NSISExecution.integrated_innovation_preserves_fixed_coordinates

-- Population fitness dominance and verified-witness preservation.
#print axioms M311.Complexity.SAT.NSISPopulation.eliteStep_dominates
#print axioms M311.Complexity.SAT.NSISPopulation.dominates_trans
#print axioms M311.Complexity.SAT.NSISPopulation.all_1000_lanes_preserve_fitness
#print axioms M311.Complexity.SAT.NSISPopulation.clauseFitness_eq_length_iff
#print axioms M311.Complexity.SAT.NSISPopulation.elite_preserves_verified_witness
#print axioms M311.Complexity.SAT.NSISPopulation.verified_witness_survives_elite_generation

-- Exact rational IHO/Cayley calibration.
#print axioms M311.Complexity.Rotor.cayley_parameter_exact
#print axioms M311.Complexity.Rotor.stable_mode_is_1787_over_2000
#print axioms M311.Complexity.Rotor.unstable_mode_is_2000_over_1787
#print axioms M311.Complexity.Rotor.ihoCayleyStep_stable_mode_q
#print axioms M311.Complexity.Rotor.ihoCayleyStep_stable_mode_p
#print axioms M311.Complexity.Rotor.ihoCayleyStep_unstable_mode_q
#print axioms M311.Complexity.Rotor.ihoCayleyStep_unstable_mode_p

-- Exact rational IHO frequency and Plücker/Klein bridge.
#print axioms M311.Geometry.wedge_coordinates_satisfy_klein
#print axioms M311.Geometry.frameCoordinates_on_klein
#print axioms M311.Geometry.actFrame4_preserves_klein
#print axioms M311.Geometry.actFrame4_coordinates_are_wedge
#print axioms M311.Geometry.kleinRat_scale
#print axioms M311.Geometry.plucker_band_ordered
#print axioms M311.Complexity.Rotor.iho_frequency_band_ordered
#print axioms M311.Complexity.Rotor.joint_state_has_banded_frequency
#print axioms M311.Complexity.Rotor.joint_state_has_klein_point
#print axioms M311.Complexity.Rotor.joint_state_band_coordinate_admissible

-- Specialized exact two-mode Cayley lift on Gr(2,4).
#print axioms M311.Complexity.Rotor.twoModeIhoCayleyLift4_blocks
#print axioms M311.Complexity.Rotor.twoModeIhoCayleyLift4_preserves_klein
#print axioms M311.Complexity.Rotor.twoModeIhoCayleyLift4_coordinates_are_wedge
