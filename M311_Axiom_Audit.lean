import M311_Bitcoin_Entry11_Frequency_IHO_SEB
import M311_Live_Spectral_Equivalence
import M311_SAT_Witness_Verifier
import M311_SAT_Exhaustive_Decision
import M311_SAT_Population_Bridge
import M311_SAT_Symbolic_Population
import M311_SEB_NonProgress_Witness
import M311_Progress_Rank_Contract

/-!
M-311 theorem axiom inventory.
The CI log must be inspected for each theorem's axiom set. Standard Lean
foundational axioms may appear; sorryAx or project-specific axioms are not
accepted as proof closure.
-/

#print axioms M311.Bitcoin.Entry11.nextMode_idempotent
#print axioms M311.LiveSpectralEquivalence.eigenvalue_iff_det_shifted_eq_zero
#print axioms M311.LiveSpectralEquivalence.m311_live_spectral_frequency_bridge_iff
#print axioms M311.LiveSpectralEquivalence.nonzero_determinant_falsifies_linear_bridge
#print axioms M311.Complexity.SAT.witness_checker_iff
#print axioms M311.Complexity.SAT.exhaustiveDecision_correct
#print axioms M311.Complexity.SAT.populationDecision_correct
#print axioms M311.Complexity.SAT.symbolicPopulationDecision_correct
#print axioms M311.Complexity.Progress.rank_relation_wellFounded
#print axioms M311.Complexity.Progress.descending_nat_chain_bound
#print axioms M311.Bitcoin.Entry11.current_seb_does_not_force_strict_progress
