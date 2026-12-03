import M311_SAT_Witness_Verifier

/-!
# M-311 finite population SAT bridge

This module gives a concrete, kernel-checked population semantics for SAT:
the initial population is the finite set of all Boolean assignments and
selection retains exactly those accepted by the independent witness checker.

This is population-based and does not use gradients or backpropagation.
It is intentionally an exhaustive reference construction with 2^n
individuals. It is not a polynomial-time solver and does not establish
that the proposed M-311 harmonic dynamics can generate this population
efficiently.
-/

namespace M311
namespace Complexity
namespace SAT

/-- Initial population: every Boolean assignment is represented once. -/
def universalPopulation {n : ℕ} : Finset (Assignment n) := Finset.univ

/-- Selection: retain exactly the assignments accepted by the verifier. -/
def verifiedPopulation {n : ℕ} (f : CNF n) : Finset (Assignment n) :=
  (universalPopulation.filter fun a => checkWitness f a = true)

/-- Membership in the selected population is exactly witness acceptance. -/
theorem mem_verifiedPopulation {n : ℕ} (f : CNF n)
    (a : Assignment n) :
    a ∈ verifiedPopulation f ↔ checkWitness f a = true := by
  simp [verifiedPopulation, universalPopulation]

/-- A nonempty selected population is exactly a satisfiable formula. -/
theorem verifiedPopulation_nonempty_iff {n : ℕ} (f : CNF n) :
    (verifiedPopulation f).Nonempty ↔ IsSAT f := by
  constructor
  · rintro ⟨a, ha⟩
    exact ⟨a, (mem_verifiedPopulation f a).mp ha⟩
  · rintro ⟨a, ha⟩
    exact ⟨a, (mem_verifiedPopulation f a).mpr ha⟩

/-- Population-level YES/NO decision based on verified survivors. -/
def populationDecision {n : ℕ} (f : CNF n) : Bool :=
  decide (verifiedPopulation f).Nonempty

/-- The population decision is sound and complete for both SAT and UNSAT. -/
theorem populationDecision_correct {n : ℕ} (f : CNF n) :
    populationDecision f = true ↔ IsSAT f := by
  simp [populationDecision, verifiedPopulation_nonempty_iff]

/-- The complete initial population has exactly 2^n assignments. -/
theorem universalPopulation_cardinality (n : ℕ) :
    (universalPopulation (n := n)).card = 2 ^ n := by
  simp [universalPopulation, Assignment, Fintype.card_fun]

/--
The finite population bridge supplies an exact semantic reference for
candidate selection. Its initial population is exponential; no polynomial
bound is asserted.
-/
theorem population_size_is_exponential (n : ℕ) :
    (universalPopulation (n := n)).card = 2 ^ n :=
  universalPopulation_cardinality n

end SAT
end Complexity
end M311
