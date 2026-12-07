import M311

/-!
# M-311 theorem-root axiom audit

This file forces Lean to print the trusted axioms used by the principal
SAT-verifier, population-semantics, SEB-controller, and progress-obstruction
theorem roots. CI rejects any root whose dependency closure contains sorryAx.
The output is retained as a workflow artifact.
-/

#print axioms M311.Complexity.SAT.witness_checker_sound
#print axioms M311.Complexity.SAT.witness_checker_complete
#print axioms M311.Complexity.SAT.exhaustiveDecision_correct
#print axioms M311.Complexity.SAT.populationDecision_correct
#print axioms M311.Complexity.SAT.symbolicPopulation_nonempty_iff
#print axioms M311.Bitcoin.Entry11.stationary_state_is_seb_self_loop
#print axioms M311.Complexity.Progress.no_strict_nat_rank_for_current_seb
