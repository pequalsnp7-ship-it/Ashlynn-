import M311_SAT_Witness_Verifier

/-!
# Symbolic M-311 SAT population

A population need not be materialized as a Finset of all assignments.
Represent it intensionally by the input CNF's membership predicate. This
stores the formula and answers membership by the independent witness checker.
It preserves every satisfying assignment exactly and does not construct the
2^n-element assignment universe.

Important boundary: deciding whether this symbolic population is empty is
still SAT. This representation removes exponential initialization, not the
hard decision problem. No polynomial-time SAT algorithm is claimed.
-/

namespace M311
namespace Complexity
namespace SAT

/-- Intensional population: membership is defined by the CNF verifier. -/
def symbolicPopulation {n : ℕ} (f : CNF n) : Set (Assignment n) :=
  {a | checkWitness f a = true}

/-- Exact membership: no satisfying assignment is dropped or added. -/
theorem mem_symbolicPopulation_iff {n : ℕ} (f : CNF n)
    (a : Assignment n) :
    a ∈ symbolicPopulation f ↔ checkWitness f a = true := Iff.rfl

/-- Exact semantic characterization of the symbolic population. -/
theorem mem_symbolicPopulation_iff_semantics {n : ℕ} (f : CNF n)
    (a : Assignment n) :
    a ∈ symbolicPopulation f ↔ CNFSatisfied a f := by
  exact (mem_symbolicPopulation_iff f a).trans (evalCNF_correct a f)

/-- The symbolic population is nonempty exactly when the CNF is SAT. -/
theorem symbolicPopulation_nonempty_iff {n : ℕ} (f : CNF n) :
    (symbolicPopulation f).Nonempty ↔ IsSAT f := by
  constructor
  · rintro ⟨a, ha⟩
    exact ⟨a, (mem_symbolicPopulation_iff f a).mp ha⟩
  · rintro ⟨a, ha⟩
    exact ⟨a, (mem_symbolicPopulation_iff f a).mpr ha⟩

/-- Symbolic population decision specification (not an efficient executable solver). -/
def symbolicPopulationDecision {n : ℕ} (f : CNF n) : Prop :=
  (symbolicPopulation f).Nonempty

theorem symbolicPopulationDecision_correct {n : ℕ} (f : CNF n) :
    symbolicPopulationDecision f ↔ IsSAT f :=
  symbolicPopulation_nonempty_iff f

/--
Construction is formula-sized at the representation level: the symbolic
population is the verifier predicate over the original CNF, not a list or
Finset of candidate assignments. This theorem records that the exact
predicate is definitionally the input verifier.
-/
theorem symbolicPopulation_is_verifier_predicate {n : ℕ} (f : CNF n) :
    symbolicPopulation f = {a | checkWitness f a = true} := rfl

end SAT
end Complexity
end M311
