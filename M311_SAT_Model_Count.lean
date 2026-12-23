import M311_SAT_Witness_Verifier

/-!
# Exact model-count semantics for the M-311 SAT verifier.

This file specifies the exact number of accepted Boolean assignments and
closes the semantic interface needed by a counting-based decision engine.
The finite set used here is a specification; it is not an efficient
enumeration algorithm and carries no subexponential or polynomial runtime
claim.
-/

namespace M311
namespace Complexity
namespace SAT

/-- All assignments accepted by the independent witness checker. -/
def satisfyingAssignments {n : ℕ} (f : CNF n) : Finset (Assignment n) :=
  Finset.univ.filter fun a => checkWitness f a = true

/-- Exact number of satisfying assignments among all n-variable assignments. -/
def modelCount {n : ℕ} (f : CNF n) : ℕ :=
  (satisfyingAssignments f).card

/-- The count is positive exactly when the independent verifier accepts
at least one assignment. -/
theorem modelCount_pos_iff_IsSAT {n : ℕ} (f : CNF n) :
    0 < modelCount f ↔ IsSAT f := by
  rw [modelCount]
  rw [Finset.card_pos]
  simp [satisfyingAssignments, IsSAT, Finset.Nonempty]

/-- Zero exact count is equivalent to the absence of any satisfying witness. -/
theorem modelCount_eq_zero_iff_not_IsSAT {n : ℕ} (f : CNF n) :
    modelCount f = 0 ↔ ¬ IsSAT f := by
  constructor
  · intro h hsat
    have hpos := (modelCount_pos_iff_IsSAT f).2 hsat
    omega
  · intro h
    by_contra hne
    have hpos : 0 < modelCount f := by omega
    exact h ((modelCount_pos_iff_IsSAT f).1 hpos)

/-- Exact count is bounded by the complete assignment-space cardinality. -/
theorem modelCount_le_assignment_count {n : ℕ} (f : CNF n) :
    modelCount f ≤ 2 ^ n := by
  unfold modelCount satisfyingAssignments
  calc
    (Finset.univ.filter fun a : Assignment n => checkWitness f a = true).card
        ≤ Finset.univ.card :=
          Finset.card_le_card (Finset.filter_subset _ _)
    _ = 2 ^ n := by
      simp [Assignment, Fintype.card_fun]

/-- A positive model count can be converted into a checked SAT witness. -/
theorem modelCount_positive_yields_witness {n : ℕ} (f : CNF n)
    (h : 0 < modelCount f) :
    ∃ a : Assignment n, checkWitness f a = true :=
  (modelCount_pos_iff_IsSAT f).1 h

/-- A zero model count proves UNSAT relative to the exact verifier semantics. -/
theorem modelCount_zero_proves_unsat {n : ℕ} (f : CNF n)
    (h : modelCount f = 0) :
    ¬ IsSAT f :=
  (modelCount_eq_zero_iff_not_IsSAT f).1 h

end SAT
end Complexity
end M311
