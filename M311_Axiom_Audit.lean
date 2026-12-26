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

#print axioms Ashlynn.M311.Bounty.encode_length
#print axioms Ashlynn.M311.Bounty.eligible_requires_authorization
#print axioms Ashlynn.M311.Bounty.eligible_requires_reproduction
#print axioms Ashlynn.M311.Bounty.eligible_requires_complete_evidence
#print axioms Ashlynn.M311.Bounty.eligible_requires_established_impact
#print axioms Ashlynn.M311.Bounty.eligible_requires_matching_digest
#print axioms Ashlynn.M311.Bounty.symbol_indicator_alone_is_insufficient
#print axioms Ashlynn.M311.Bounty.out_of_scope_not_eligible
#print axioms Ashlynn.M311.Bounty.classification_reportable_iff
