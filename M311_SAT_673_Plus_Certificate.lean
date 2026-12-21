import M311_SAT_Witness_Verifier
import M311_SAT_Exhaustive_Decision
import M311_SAT_Population_Bridge
import M311_SAT_Symbolic_Population

/-!
# M-311 SAT semantic certificate — evidence-bounded seal

This module packages the SAT semantic results currently established by the
source modules into one reusable Lean proposition.

It certifies witness-checker soundness/completeness and the correctness of
the exhaustive and population-semantic specifications. The exhaustive
reference has 2^n assignments. This certificate does NOT claim a
polynomial-time 3-SAT algorithm, an efficient M-311 reachability theorem,
polynomial worst-case runtime, or P = NP.

A polynomial-time solver certificate must additionally connect a concrete
M-311 transition to the Boolean witness, prove progress/termination for that
transition, and prove polynomial bit-cost. Those facts are not inferred here.
-/

namespace M311
namespace Complexity
namespace SAT

/-- The exact semantic SAT facts bundled for independent kernel checking. -/
structure SATSemanticCertificate (n : ℕ) (f : CNF n) : Prop where
  witnessSound :
    ∀ a : Assignment n, checkWitness f a = true → CNFSatisfied a f
  witnessComplete :
    ∀ a : Assignment n, CNFSatisfied a f → checkWitness f a = true
  exhaustiveYes :
    exhaustiveDecision f = true ↔ IsSAT f
  exhaustiveNo :
    exhaustiveDecision f = false ↔ ¬ IsSAT f
  finitePopulationCorrect :
    populationDecision f = true ↔ IsSAT f
  symbolicPopulationCorrect :
    symbolicPopulationDecision f ↔ IsSAT f
  referencePopulationSize :
    Fintype.card (Assignment n) = 2 ^ n

/-- Construct the semantic certificate from the source theorems. -/
theorem sat_semantic_certificate (n : ℕ) (f : CNF n) :
    SATSemanticCertificate n f := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro a h
    exact witness_checker_sound f a h
  · intro a h
    exact witness_checker_complete f a h
  · exact exhaustiveDecision_correct f
  · exact exhaustiveDecision_no_iff f
  · exact populationDecision_correct f
  · exact symbolicPopulationDecision_correct f
  · exact assignment_space_cardinality n

/-- The exhaustive reference's explicit size boundary. -/
theorem sat_semantic_certificate_exponential_reference_size (n : ℕ) :
    Fintype.card (Assignment n) = 2 ^ n :=
  assignment_space_cardinality n

end SAT
end Complexity
end M311
