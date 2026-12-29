import M311_SAT_Witness_Verifier
import M311_SAT_Population_Bridge
import M311_Progress_Rank_Contract
import M311_Plucker_Klein
import M311_Spectral_Population_Ranking
import M311_Bitcoin_Entry11_NSIS_Bridge
import M311_Bitcoin_Header_Consensus

/-!
Independent exported-root axiom audit.
This file must be elaborated only after the imported project has built.
The CI source scan runs separately even if this file cannot be compiled.
-/

#print axioms M311.Complexity.SAT.witness_checker_sound
#print axioms M311.Complexity.SAT.witness_checker_complete
#print axioms M311.Complexity.SAT.witness_checker_iff
#print axioms M311.Complexity.SAT.sat_has_semantic_witness
#print axioms M311.Complexity.SAT.semantic_witness_proves_sat
#print axioms M311.Complexity.SAT.populationDecision_correct
#print axioms M311.Complexity.Progress.rank_relation_wellFounded
#print axioms M311.Complexity.Progress.strict_progress_excludes_self_loop
#print axioms M311.Complexity.Progress.descending_nat_chain_bound
#print axioms M311.Geometry.decomposable_coordinates_obey_klein
#print axioms M311.Geometry.klein_relation_scale
#print axioms M311.Bitcoin.Entry11.minkowski_value_preserved
#print axioms M311.Bitcoin.Entry11.nsis_seb_preserves_cycle_order
#print axioms M311.Bitcoin.Consensus.genesis_compact_target_exact
#print axioms M311.Bitcoin.Consensus.genesis_compact_target_flags
#print axioms M311.Bitcoin.Consensus.validPoW_hash_below_target
#print axioms M311.Bitcoin.Consensus.validPoW_requires_admissible_compact_target

#print axioms M311.Population.alignment_is_primary_rank_coordinate
#print axioms M311.Population.separation_is_secondary_rank_coordinate
#print axioms M311.Population.stronger_alignment_precedes_within_front
#print axioms M311.Population.stronger_separation_precedes_when_alignment_equal
#print axioms M311.Population.pareto_dominance_preserves_spectral_bounds
#print axioms M311.Population.eigenspace_bounds_nonnegative
