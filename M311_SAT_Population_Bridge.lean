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
  deriving DecidableEq

/-- Set-valued view of the finite candidate population. -/
def coupledCandidateSet {n : ℕ} (s : CoupledPopulationState n) :
    Set (Assignment n) :=
  {a | a ∈ s.candidates}

@[simp] theorem mem_coupledCandidateSet {n : ℕ}
    (s : CoupledPopulationState n) (a : Assignment n) :
    a ∈ coupledCandidateSet s ↔ a ∈ s.candidates := Iff.rfl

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


/-! ## Concrete verifier-driven population selection

This transition is executable over a finite candidate population. It retains
exactly the candidates accepted by the independent CNF witness checker.
It is a correctness reference, not an efficient way to generate or inspect
an exponentially large initial population.
-/

/-- One verifier-driven population update, carrying the next controller state. -/
def verifierSelection {n : ℕ} (f : CNF n)
    (s : CoupledPopulationState n)
    (nextFreq : M311.Bitcoin.Entry11.FrequencyState) :
    CoupledPopulationState n :=
  { candidates := s.candidates.filter (fun a => checkWitness f a)
    freq := nextFreq }

/-- Every selected candidate is an independently accepted witness. -/
theorem mem_verifierSelection {n : ℕ} (f : CNF n)
    (s : CoupledPopulationState n) (nextFreq : M311.Bitcoin.Entry11.FrequencyState)
    (a : Assignment n) :
    a ∈ (verifierSelection f s nextFreq).candidates ↔
      a ∈ s.candidates ∧ checkWitness f a = true := by
  simp [verifierSelection]

/-- Selection preserves existence of a witness, in both directions. -/
theorem verifierSelection_sat_iff {n : ℕ} (f : CNF n)
    (s : CoupledPopulationState n) (nextFreq : M311.Bitcoin.Entry11.FrequencyState) :
    (∃ a ∈ (verifierSelection f s nextFreq).candidates,
      checkWitness f a = true) ↔
    (∃ a ∈ s.candidates, checkWitness f a = true) := by
  constructor
  · rintro ⟨a, ha, hcheck⟩
    exact ⟨a, (mem_verifierSelection f s nextFreq a).mp ha |>.1, hcheck⟩
  · rintro ⟨a, ha, hcheck⟩
    exact ⟨a, (mem_verifierSelection f s nextFreq a).mpr ⟨ha, hcheck⟩, hcheck⟩

/-- Every selected member is a subset of the prior candidate population. -/
theorem verifierSelection_subset {n : ℕ} (f : CNF n)
    (s : CoupledPopulationState n) (nextFreq : M311.Bitcoin.Entry11.FrequencyState) :
    (verifierSelection f s nextFreq).candidates ⊆ s.candidates := by
  intro a ha
  exact (mem_verifierSelection f s nextFreq a).mp ha |>.1

/-- If at least one candidate fails the verifier, selection strictly lowers
the finite candidate-count rank while retaining every satisfying witness. -/
theorem verifierSelection_strict_rank_of_rejected {n : ℕ} (f : CNF n)
    (s : CoupledPopulationState n) (nextFreq : M311.Bitcoin.Entry11.FrequencyState)
    (hRejected : ∃ a ∈ s.candidates, checkWitness f a = false) :
    coupledRank (verifierSelection f s nextFreq) < coupledRank s := by
  apply Finset.card_lt_card
  apply Finset.ssubset_iff_subset_ne.mpr
  constructor
  · exact verifierSelection_subset f s nextFreq
  · intro hEq
    rcases hRejected with ⟨a, ha, hfalse⟩
    have hmem : a ∈ (verifierSelection f s nextFreq).candidates := by
      rw [hEq]
      exact ha
    have htrue := (mem_verifierSelection f s nextFreq a).mp hmem |>.2
    simp [hfalse] at htrue

/-- A single verifier-selection update has both exact witness preservation
and strict finite-rank descent whenever a rejected candidate is present. -/
theorem verifierSelection_progress_and_preservation {n : ℕ} (f : CNF n)
    (s : CoupledPopulationState n) (nextFreq : M311.Bitcoin.Entry11.FrequencyState)
    (hRejected : ∃ a ∈ s.candidates, checkWitness f a = false)
    (hHasSat : ∃ a ∈ s.candidates, checkWitness f a = true) :
    coupledRank (verifierSelection f s nextFreq) < coupledRank s ∧
    ∃ a ∈ (verifierSelection f s nextFreq).candidates,
      checkWitness f a = true := by
  exact ⟨verifierSelection_strict_rank_of_rejected f s nextFreq hRejected,
    (verifierSelection_sat_iff f s nextFreq).mpr hHasSat⟩


/-- Once verifier selection has run, repeating the same selection cannot
change the candidate set. Thus this transition alone has no iterative
candidate-generation mechanism: after one pass it reaches a population
fixed point, while the controller state may continue changing separately. -/
theorem verifierSelection_candidate_idempotent {n : ℕ} (f : CNF n)
    (s : CoupledPopulationState n)
    (nextFreq : M311.Bitcoin.Entry11.FrequencyState) :
    (verifierSelection f (verifierSelection f s nextFreq) nextFreq).candidates =
      (verifierSelection f s nextFreq).candidates := by
  ext a
  simp [verifierSelection]

end SAT
end Complexity
end M311
