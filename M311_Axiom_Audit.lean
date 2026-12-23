import M311
import KernelAuditCore
import M311_SAT_UNSAT_Certificate
import M311_LRAT_Soundness

/-!
# M-311 theorem-root axiom audit

This file makes the trusted assumptions of the principal checked declarations
visible in CI. The workflow rejects sorryAx; the printed lists are retained
as a verification artifact. This audit does not turn conditional contracts
into algorithmic proofs and does not claim polynomial-time SAT.
-/

#print axioms M311.Complexity.SAT.witness_checker_sound
#print axioms M311.Complexity.SAT.witness_checker_complete
#print axioms M311.Complexity.SAT.populationDecision_correct
#print axioms M311.Complexity.SAT.symbolicPopulationDecision_correct
#print axioms M311.Complexity.SAT.exhaustiveDecision_correct
#print axioms M311.Complexity.SAT.unsat_certificate_sound
#print axioms M311.Complexity.SAT.unsat_certificate_complete
#print axioms M311.Complexity.SAT.unsat_iff_has_checked_certificate
#print axioms M311.Complexity.SAT.encodeLRATLiteral_eval
#print axioms M311.Complexity.SAT.encodeLRATClause_eval
#print axioms M311.Complexity.SAT.encodeLRATCNF_eval
#print axioms M311.Complexity.SAT.lrat_check_sound_for_m311
#print axioms M311.Complexity.Progress.rank_relation_wellFounded
#print axioms M311.Complexity.Progress.strict_progress_excludes_self_loop
#print axioms M311.Geometry.decomposable_coordinates_obey_klein
#print axioms M311.Bitcoin.Entry11.seb_preserves_entry_admissible
#print axioms M311.Bitcoin.Entry11.current_seb_contract_has_no_progress_guarantee
#print axioms KernelAuditCore.readout_sound
#print axioms KernelAuditCore.step_budget_from_uniform_drop
