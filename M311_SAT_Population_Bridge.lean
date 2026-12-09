import M311_SAT_Witness_Verifier
import M311_Bitcoin_Entry11_Frequency_IHO_SEB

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

The coupled state below uses the repository's actual SAT Assignment/CNF
definitions and actual Channel 37 FrequencyState. Witness preservation is
an explicit transition premise; it is not inferred from candidate-count
descent or from frequency admissibility.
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

/-- The finite population bridge supplies an exact semantic reference. -/
theorem population_size_is_exponential (n : ℕ) :
    (universalPopulation (n := n)).card = 2 ^ n :=
  universalPopulation_cardinality n

/-- A coupled population state using the repository's concrete types. -/
structure CoupledPopulationState (n : ℕ) where
  candidates : Finset (Assignment n)
  freq : M311.Bitcoin.Entry11.FrequencyState
  deriving DecidableEq, Repr

/-- Set-valued view of the finite candidate population. -/
def symbolicPopulation {n : ℕ} (s : CoupledPopulationState n) :
    Set (Assignment n) :=
  {a | a ∈ s.candidates}

@[simp] theorem mem_symbolicPopulation {n : ℕ}
    (s : CoupledPopulationState n) (a : Assignment n) :
    a ∈ symbolicPopulation s ↔ a ∈ s.candidates := Iff.rfl

/-- Candidate-count rank; it does not by itself measure frequency bit-cost. -/
def coupledRank {n : ℕ} (s : CoupledPopulationState n) : ℕ :=
  s.candidates.card

/-- A transition is valid progress only when its Nat rank strictly decreases. -/
def ValidProgressStep {State : Type}
    (step : State → State → Prop) (rank : State → ℕ)
    (s t : State) : Prop :=
  step s t ∧ rank t < rank s

/-- No state can make a strict Nat-rank descent to itself. -/
theorem valid_progress_not_stationary
    {State : Type} (step : State → State → Prop)
    (rank : State → ℕ) (s : State) :
    ¬ ValidProgressStep step rank s s := by
  intro h
  exact Nat.lt_irrefl _ h.2

/-- The exact witness-preservation obligation for a concrete CNF. -/
def PreservesWitness {n : ℕ} (f : CNF n)
    (s t : CoupledPopulationState n) : Prop :=
  (∃ a ∈ s.candidates, checkWitness f a = true) →
  (∃ a' ∈ t.candidates, checkWitness f a' = true)

/-- Any transition family with an explicit preservation proof retains SAT witnesses. -/
theorem progress_preserves_witness {n : ℕ}
    (step : CoupledPopulationState n → CoupledPopulationState n → Prop)
    (rank : CoupledPopulationState n → ℕ) (f : CNF n)
    (hPres : ∀ s t, step s t → PreservesWitness f s t)
    (s t : CoupledPopulationState n)
    (hProg : ValidProgressStep step rank s t)
    (hHasSat : ∃ a ∈ s.candidates, checkWitness f a = true) :
    ∃ a' ∈ t.candidates, checkWitness f a' = true := by
  exact hPres s t hProg.1 hHasSat

/-- Conditional non-trap statement: no valid progress step exists if none exists. -/
theorem no_valid_progress_from_stuck_state
    {State : Type} (step : State → State → Prop)
    (rank : State → ℕ) (s : State)
    (hNoStep : ¬ ∃ t, ValidProgressStep step rank s t) :
    ∀ t, ¬ ValidProgressStep step rank s t := by
  intro t ht
  exact hNoStep ⟨t, ht⟩

end SAT
end Complexity
end M311
