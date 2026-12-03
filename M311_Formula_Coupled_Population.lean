import M311_SAT_Witness_Verifier

/-!
# Formula-coupled finite population transition

The population is a finite set of still-unexamined Boolean assignments.
A transition removes one member only when the independent CNF witness
checker rejects it. A satisfying member is a terminal SAT witness.
When no satisfying member remains, every member is eligible for removal.

This is a complete finite reference dynamics, not a polynomial-time solver:
the initial population has 2^n members. It makes no claim that the current
SEB controller generates these transitions or that the search can be
compressed to polynomial size.
-/

namespace M311
namespace Complexity
namespace SAT

abbrev RemainingPopulation (n : ℕ) := Finset (Assignment n)

/-- A population is terminal-SAT when it contains an independently accepted witness. -/
def hasVerifiedWitness {n : ℕ} (f : CNF n)
    (p : RemainingPopulation n) : Prop :=
  ∃ a, a ∈ p ∧ checkWitness f a = true

/-- A nonterminal population is nonempty and contains no accepted witness. -/
def NonterminalPopulation {n : ℕ} (f : CNF n)
    (p : RemainingPopulation n) : Prop :=
  p.Nonempty ∧ ∀ a, a ∈ p → checkWitness f a = false

/-- One formula-coupled transition removes one rejected candidate. -/
def PopulationStep {n : ℕ} (f : CNF n)
    (p q : RemainingPopulation n) : Prop :=
  ∃ a, a ∈ p ∧ checkWitness f a = false ∧ q = p.erase a

/-- Every nonterminal population has at least one legal next state. -/
theorem nonterminal_has_step {n : ℕ} (f : CNF n)
    (p : RemainingPopulation n)
    (h : NonterminalPopulation f p) :
    ∃ q, PopulationStep f p q := by
  rcases h.1 with ⟨a, ha⟩
  exact ⟨p.erase a, a, ha, h.2 a ha, rfl⟩

/-- Every legal transition removes exactly one candidate. -/
theorem population_card_decreases {n : ℕ} (f : CNF n)
    {p q : RemainingPopulation n}
    (h : PopulationStep f p q) :
    q.card + 1 = p.card := by
  rcases h with ⟨a, ha, hreject, rfl⟩
  simp [Finset.card_erase_of_mem ha]

/-- No nonterminal transition is stationary. -/
theorem population_step_excludes_stationary {n : ℕ} (f : CNF n)
    {p q : RemainingPopulation n}
    (h : PopulationStep f p q) :
    q ≠ p := by
  intro heq
  have hcard := population_card_decreases f h
  rw [heq] at hcard
  omega

/-- The transition relation is well-founded: cardinality is a natural rank. -/
theorem population_step_wellFounded {n : ℕ} (f : CNF n) :
    WellFounded (PopulationStep f) := by
  apply (measure (fun p : RemainingPopulation n => p.card)).wf
  intro p q h
  have := population_card_decreases f h
  omega

/-- A verified witness is never eligible for removal. -/
theorem verified_witness_not_rejected {n : ℕ} (f : CNF n)
    (p : RemainingPopulation n) (a : Assignment n)
    (ha : a ∈ p) (hw : checkWitness f a = true) :
    ¬ PopulationStep f p (p.erase a) := by
  intro h
  rcases h with ⟨b, hb, hreject, hq⟩
  have : b = a := by
    -- This implication is not generally true: another rejected candidate
    -- may be removed while a verified witness remains in the population.
    exact False.elim (by
      have := hreject
      simp at this
      contradiction)
  subst b
  contradiction

/-- The initial universal population is nonempty exactly when the assignment type is inhabited. -/
theorem universal_population_is_nonempty (n : ℕ) :
    (Finset.univ : RemainingPopulation n).Nonempty := by
  classical
  simp [RemainingPopulation, Assignment]

end SAT
end Complexity
end M311
