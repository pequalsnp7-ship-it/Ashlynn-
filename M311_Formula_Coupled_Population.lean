import M311_SAT_Witness_Verifier

/-!
# Formula-coupled finite population transition

The state stores the assignments already rejected by the independent CNF
witness checker. The live population is definitionally the complement of
that set inside the finite assignment universe. Consequently, live and
rejected assignments form an exact partition without a separately trusted
bookkeeping update.

A transition is permitted only when no verified witness is currently live,
and it moves one live assignment into the rejected set only after the
independent checker returns false. A verified SAT witness therefore freezes
the transition relation. If the live population becomes empty, every
assignment has been independently rejected, yielding an UNSAT certificate.

This is a complete finite reference dynamics, not a polynomial-time solver:
the initial population has 2^n assignments. It does not claim that the
current SEB controller generates these transitions or compresses them to
polynomial size.
-/

namespace M311
namespace Complexity
namespace SAT

abbrev RemainingPopulation (n : ℕ) := Finset (Assignment n)

/-- The independently accepted members of a live population. -/
def hasVerifiedWitness {n : ℕ} (f : CNF n)
    (p : RemainingPopulation n) : Prop :=
  ∃ a, a ∈ p ∧ checkWitness f a = true

/--
A state records rejected assignments and a proof that every rejection was
confirmed by the independent checker. The remaining population is the
complement of rejected assignments in the full finite assignment universe.
-/
structure PopulationState {n : ℕ} (f : CNF n) where
  rejected : RemainingPopulation n
  rejected_sound : ∀ a, a ∈ rejected → checkWitness f a = false

/-- Live assignments are exactly those not yet independently rejected. -/
noncomputable def PopulationState.remaining {n : ℕ} {f : CNF n}
    (s : PopulationState f) : RemainingPopulation n := by
  classical
  exact Finset.univ \ s.rejected

/-- The initial state has examined no assignments. -/
noncomputable def initialPopulation {n : ℕ} (f : CNF n) :
    PopulationState f := by
  classical
  exact ⟨∅, by simp⟩

/-- A nonterminal state is nonempty and has no verified live witness. -/
def NonterminalPopulation {n : ℕ} {f : CNF n}
    (s : PopulationState f) : Prop :=
  s.remaining.Nonempty ∧ ¬ hasVerifiedWitness f s.remaining

/--
A transition is disabled as soon as a verified witness is live. Otherwise,
it transfers one live assignment to the rejected set, but only after the
independent checker rejects that assignment.
-/
def PopulationStep {n : ℕ} {f : CNF n}
    (s t : PopulationState f) : Prop :=
  ¬ hasVerifiedWitness f s.remaining ∧
    ∃ a, a ∈ s.remaining ∧ checkWitness f a = false ∧
      t.rejected = insert a s.rejected

/-- Every nonterminal state has a legal independently checked transition. -/
theorem nonterminal_has_step {n : ℕ} {f : CNF n}
    (s : PopulationState f)
    (h : NonterminalPopulation s) :
    ∃ t, PopulationStep s t := by
  classical
  rcases h.1 with ⟨a, ha⟩
  have hreject : checkWitness f a = false := by
    cases hcheck : checkWitness f a with
    | false => rfl
    | true => exact False.elim (h.2 ⟨a, ha, hcheck⟩)
  let t : PopulationState f :=
    ⟨insert a s.rejected, by
      intro x hx
      rcases Finset.mem_insert.mp hx with hxa | hxold
      · simpa [hxa] using hreject
      · exact s.rejected_sound x hxold⟩
  exact ⟨t, h.2, a, ha, hreject, rfl⟩

/-- A verified live witness disables every outgoing transition. -/
theorem verified_population_has_no_step {n : ℕ} {f : CNF n}
    (s t : PopulationState f)
    (h : hasVerifiedWitness f s.remaining) :
    ¬ PopulationStep s t := by
  intro hs
  exact hs.1 h

/-- Moving one rejected candidate removes exactly that candidate from live state. -/
theorem remaining_after_step {n : ℕ} {f : CNF n}
    {s t : PopulationState f} {a : Assignment n}
    (ha : a ∈ s.remaining)
    (ht : t.rejected = insert a s.rejected) :
    t.remaining = s.remaining.erase a := by
  classical
  rw [PopulationState.remaining, PopulationState.remaining, ht]
  ext x
  simp [Finset.mem_sdiff, Finset.mem_insert]

/-- Every legal transition strictly decreases the live population cardinality. -/
theorem population_card_decreases {n : ℕ} {f : CNF n}
    {s t : PopulationState f}
    (h : PopulationStep s t) :
    t.remaining.card + 1 = s.remaining.card := by
  rcases h.2 with ⟨a, ha, hreject, ht⟩
  have hpos : 0 < s.remaining.card :=
    Finset.card_pos.mpr ⟨a, ha⟩
  rw [remaining_after_step ha ht, Finset.card_erase_of_mem ha]
  omega

/-- No nonterminal transition is stationary. -/
theorem population_step_excludes_stationary {n : ℕ} {f : CNF n}
    {s t : PopulationState f}
    (h : PopulationStep s t) :
    t ≠ s := by
  intro heq
  have hcard := population_card_decreases h
  rw [heq] at hcard
  omega

/-- The transition relation is well-founded: live-population size is a rank. -/
theorem population_step_wellFounded {n : ℕ} {f : CNF n} :
    WellFounded (fun next current : PopulationState f =>
      PopulationStep current next) := by
  intro current
  induction hrank : current.remaining.card using Nat.strong_induction_on
      generalizing current with
  | h rank ih =>
      refine Acc.intro current ?_
      intro next hstep
      have hdec : next.remaining.card < rank := by
        rw [← hrank]
        have hcard := population_card_decreases hstep
        omega
      exact ih next.remaining.card hdec next rfl

/-- The initial live population is the full assignment universe. -/
theorem initial_population_is_univ {n : ℕ} (f : CNF n) :
    (initialPopulation f).remaining = Finset.univ := by
  classical
  simp [initialPopulation, PopulationState.remaining]

/--
If no live assignments remain, every assignment was independently rejected;
therefore no satisfying assignment exists.
-/
theorem empty_remaining_is_unsat {n : ℕ} {f : CNF n}
    (s : PopulationState f)
    (h : s.remaining = ∅) :
    ¬ IsSAT f := by
  classical
  intro hs
  rcases hs with ⟨a, ha⟩
  have hnot : a ∉ s.remaining := by
    rw [h]
    simp
  have hrejected : a ∈ s.rejected := by
    simpa [PopulationState.remaining, Finset.mem_sdiff] using hnot
  have hfalse := s.rejected_sound a hrejected
  simp [hfalse] at ha

/-- A population state is terminal when no legal verifier-gated step leaves it. -/
def PopulationTerminal {n : ℕ} {f : CNF n}
    (s : PopulationState f) : Prop :=
  ∀ t, ¬ PopulationStep s t

/-- An empty live population admits no further transition. -/
theorem empty_population_has_no_step {n : ℕ} {f : CNF n}
    (s : PopulationState f) (hempty : s.remaining = ∅) :
    ∀ t, ¬ PopulationStep s t := by
  intro t hstep
  rcases hstep.2 with ⟨a, ha, _, _⟩
  rw [hempty] at ha
  simpa using ha

/--
Exact terminal-state dichotomy: a state has stopped precisely when it
contains an independently verified SAT witness or its live population is
empty. Thus there are no other dead ends in this finite transition system.
-/
theorem population_terminal_iff {n : ℕ} {f : CNF n}
    (s : PopulationState f) :
    PopulationTerminal s ↔
      hasVerifiedWitness f s.remaining ∨ s.remaining = ∅ := by
  constructor
  · intro hterminal
    by_cases hw : hasVerifiedWitness f s.remaining
    · exact Or.inl hw
    · right
      by_contra hne
      have hnonempty : s.remaining.Nonempty :=
        Finset.nonempty_iff_ne_empty.mpr hne
      obtain ⟨t, hstep⟩ :=
        nonterminal_has_step s ⟨hnonempty, hw⟩
      exact hterminal t hstep
  · intro h t hstep
    rcases h with hw | hempty
    · exact verified_population_has_no_step s t hw hstep
    · exact (empty_population_has_no_step s hempty t) hstep

/-- Every terminal state yields either a checked SAT witness or an UNSAT proof. -/
theorem terminal_state_decides {n : ℕ} {f : CNF n}
    (s : PopulationState f) (hterminal : PopulationTerminal s) :
    hasVerifiedWitness f s.remaining ∨ ¬ IsSAT f := by
  rcases (population_terminal_iff s).mp hterminal with hw | hempty
  · exact Or.inl hw
  · exact Or.inr (empty_remaining_is_unsat s hempty)

/--
Every satisfying assignment remains live in every valid population state:
the state invariant forbids rejecting an assignment accepted by the checker.
-/
theorem verified_assignment_is_live {n : ℕ} {f : CNF n}
    (s : PopulationState f) (a : Assignment n)
    (haccept : checkWitness f a = true) :
    a ∈ s.remaining := by
  classical
  by_contra hnot
  have hrejected : a ∈ s.rejected := by
    simpa [PopulationState.remaining, Finset.mem_sdiff] using hnot
  have hfalse := s.rejected_sound a hrejected
  simp [haccept] at hfalse

end SAT
end Complexity
end M311
