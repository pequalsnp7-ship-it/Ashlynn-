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
#print axioms M311.Complexity.Progress.rank_relation_wellFounded
#print axioms M311.Complexity.Progress.strict_progress_excludes_self_loop
#print axioms M311.Bitcoin.Entry11.stationary_state_is_seb_self_loop
#print axioms M311.Bitcoin.Entry11.current_seb_does_not_force_strict_progress
#print axioms M311.Bitcoin.Entry11.no_strict_nat_rank_for_current_seb

#print axioms M311.Complexity.SAT.witness_descent_preserves_invariant
#print axioms M311.Complexity.SAT.witness_descent_rank_decreases
#print axioms M311.Complexity.SAT.completed_descent_preserves_sat_witness
#print axioms M311.Complexity.SAT.completed_descent_semantics

#print axioms M311.Complexity.SAT.witness_descent_strict_rank
#print axioms M311.Complexity.SAT.witness_descent_wellFounded
#print axioms M311.Complexity.SAT.witness_descent_terminal_iff_empty

/- M-311 exact rational entropy-scale shorthand verifier audit. -/
#print axioms M311.Complexity.Entropy.verifyEntropyScale_iff
#print axioms M311.Complexity.Entropy.accepted_entropy_meets_threshold
#print axioms M311.Complexity.Entropy.verifyEntropyScale_monotone
#print axioms M311.Complexity.Entropy.alignmentThreshold_passes
#print axioms M311.Complexity.Entropy.below_alignmentThreshold_rejected
