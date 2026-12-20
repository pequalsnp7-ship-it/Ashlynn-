import M311_SAT_Witness_Verifier
import M311_SAT_Exhaustive_Decision
import M311_SAT_Population_Bridge
import M311_SAT_Symbolic_Population

/-!
# SEB-independent SAT semantic slice

This root intentionally imports only the SAT verifier and SAT population
semantics. It does not import the SEB controller, Bitcoin bridge, or the
aggregate M311 root.

The theorems below establish that witness verification, finite-population
semantics, symbolic-population semantics, and the exhaustive reference
decision are logically independent of SEB. They do NOT establish that the
actual M-311 resonance dynamics reaches a satisfying assignment, nor do they
give a polynomial-time SAT/UNSAT algorithm. The finite reference population
has 2^n assignments.
-/

namespace M311
namespace Complexity
namespace SEBIndependent

open M311.Complexity.SAT

/-- The independent checker accepts exactly the semantically satisfying witnesses. -/
theorem witness_verification_iff {n : ℕ} (f : CNF n) (a : Assignment n) :
    checkWitness f a = true ↔ CNFSatisfied a f :=
  witness_checker_iff f a

/-- The symbolic population is nonempty exactly when the input CNF is satisfiable. -/
theorem symbolic_population_iff_sat {n : ℕ} (f : CNF n) :
    symbolicPopulationDecision f ↔ IsSAT f :=
  symbolicPopulationDecision_correct f

/-- The finite verified population gives a sound and complete SAT decision. -/
theorem finite_population_decision_iff_sat {n : ℕ} (f : CNF n) :
    populationDecision f = true ↔ IsSAT f :=
  populationDecision_correct f

/-- The exhaustive reference decision is exact for SAT and UNSAT. -/
theorem exhaustive_decision_iff_sat {n : ℕ} (f : CNF n) :
    exhaustiveDecision f = true ↔ IsSAT f :=
  exhaustiveDecision_correct f

/-- The explicit finite reference population has exactly 2^n members. -/
theorem finite_reference_population_cardinality (n : ℕ) :
    (universalPopulation (n := n)).card = 2 ^ n :=
  universalPopulation_cardinality n

end SEBIndependent
end Complexity
end M311
