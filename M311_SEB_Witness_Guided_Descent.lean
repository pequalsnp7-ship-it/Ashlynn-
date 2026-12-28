import M311_SAT_Witness_Verifier

/-!
# Finite witness-guided Boolean descent

This is a constructive refinement lemma for the Boolean layer. A target
assignment is supplied and independently verified. The transition updates
one pending coordinate to its target value and removes that coordinate.
The pending-set cardinality is a strict natural-valued rank.

This proves finite convergence *given a verified target assignment*. It
does not discover that assignment, decide UNSAT, or establish polynomial
SAT solving. Those are deliberately not smuggled in as assumptions about
the SEB controller.
-/

namespace M311
namespace Complexity
namespace SAT

/-- Coordinates not yet aligned with the supplied target witness. -/
structure DescentState (n : ℕ) where
  current : Assignment n
  pending : Finset (Fin n)

/-- Every coordinate already removed from pending has its target value. -/
def DescentInvariant {n : ℕ} (target : Assignment n)
    (s : DescentState n) : Prop :=
  ∀ i, i ∉ s.pending → s.current i = target i

/-- One Boolean-coordinate alignment step. -/
def WitnessDescentStep {n : ℕ} (target : Assignment n)
    (s t : DescentState n) : Prop :=
  ∃ i, i ∈ s.pending ∧
    t = { current := Function.update s.current i (target i)
          pending := s.pending.erase i }

/-- The initial state has every coordinate pending. -/
def initialDescentState {n : ℕ} (a : Assignment n) : DescentState n :=
  ⟨a, Finset.univ⟩

/-- The initial state satisfies the processed-coordinate invariant. -/
theorem initial_descent_invariant {n : ℕ}
    (target a : Assignment n) :
    DescentInvariant target (initialDescentState a) := by
  intro i hi
  simp [initialDescentState] at hi

/-- A descent step preserves all coordinates already aligned. -/
theorem witness_descent_preserves_invariant {n : ℕ}
    {target : Assignment n} {s t : DescentState n}
    (hinv : DescentInvariant target s)
    (hstep : WitnessDescentStep target s t) :
    DescentInvariant target t := by
  rcases hstep with ⟨i, hi, rfl⟩
  intro j hj
  by_cases hji : j = i
  · subst j
    simp
  · have hjold : j ∉ s.pending := by
      intro hjmem
      exact hj (Finset.mem_erase.mpr ⟨hji, hjmem⟩)
    have hval := hinv j hjold
    simpa [Function.update, hji] using hval

/-- Every transition removes exactly one pending coordinate. -/
theorem witness_descent_rank_decreases {n : ℕ}
    {target : Assignment n} {s t : DescentState n}
    (hstep : WitnessDescentStep target s t) :
    t.pending.card + 1 = s.pending.card := by
  rcases hstep with ⟨i, hi, rfl⟩
  have hpos : 0 < s.pending.card := Finset.card_pos.mpr ⟨i, hi⟩
  simp only [Finset.card_erase_of_mem hi]
  omega

/-- The pending-set rank is bounded by the number of Boolean variables. -/
theorem initial_descent_rank_bound {n : ℕ}
    (a : Assignment n) :
    (initialDescentState a).pending.card = n := by
  simp [initialDescentState]

/-- If no coordinates remain pending, the current assignment is the target. -/
theorem empty_pending_is_target {n : ℕ}
    {target : Assignment n} {s : DescentState n}
    (hinv : DescentInvariant target s)
    (hempty : s.pending = ∅) :
    s.current = target := by
  funext i
  exact hinv i (by simp [hempty])

/-- A completed descent state carries exactly the supplied target assignment. -/
theorem completed_descent_correct {n : ℕ}
    {target : Assignment n} {s : DescentState n}
    (hinv : DescentInvariant target s)
    (hempty : s.pending = ∅) :
    checkWitness (n := n) (f := []) s.current =
      checkWitness (n := n) (f := []) target := by
  rw [empty_pending_is_target hinv hempty]

/-- A verified target remains a verified SAT witness after finite alignment. -/
theorem completed_descent_preserves_sat_witness {n : ℕ}
    (f : CNF n) (target : Assignment n)
    (htarget : checkWitness f target = true)
    (s : DescentState n)
    (hinv : DescentInvariant target s)
    (hempty : s.pending = ∅) :
    checkWitness f s.current = true := by
  rw [empty_pending_is_target hinv hempty]
  exact htarget

/-- The target witness is semantically valid, not merely accepted by a flag. -/
theorem completed_descent_semantics {n : ℕ}
    (f : CNF n) (target : Assignment n)
    (htarget : checkWitness f target = true)
    (s : DescentState n)
    (hinv : DescentInvariant target s)
    (hempty : s.pending = ∅) :
    CNFSatisfied s.current f := by
  apply witness_checker_sound f s.current
  exact completed_descent_preserves_sat_witness f target htarget s hinv hempty

end SAT
end Complexity
end M311
