import Mathlib

/-!
# Ashlynn NSIS — lossless Boolean tableau cell codec

This module formalizes the Boolean Factor's exact one-hot representation
for an arbitrary finite tableau alphabet. It is a representation theorem:
it does not yet assert that the concrete PHG/IHO/SEB dynamics implement
machine transitions.
-/

namespace M311
namespace CookLevin
namespace BooleanFactor

variable {A : ℕ}

/-- One tableau cell is represented by one Boolean bit per alphabet symbol. -/
abbrev CellCode (A : ℕ) := Fin A → Bool

/-- Exactly one alphabet symbol is selected. -/
def OneHot {A : ℕ} (b : CellCode A) : Prop :=
  ∃! a : Fin A, b a = true

/-- Canonical one-hot encoding of a symbol. -/
def encodeCell {A : ℕ} (a : Fin A) : CellCode A :=
  fun j => decide (j = a)

/-- Every encoded symbol has exactly one active bit. -/
theorem encodeCell_oneHot (a : Fin A) : OneHot (encodeCell a) := by
  refine ⟨a, ?_, ?_⟩
  · simp [encodeCell]
  · intro b hb
    have hba : b = a := by
      simpa [encodeCell] using hb
    exact hba

/-- Decode a one-hot cell by selecting its unique active symbol. -/
noncomputable def decodeCell (b : CellCode A) (h : OneHot b) : Fin A :=
  Classical.choose h.exists

/-- The selected symbol is active. -/
theorem decodeCell_active (b : CellCode A) (h : OneHot b) :
    b (decodeCell b h) = true :=
  Classical.choose_spec h.exists

/-- Decoding the canonical encoding recovers the original symbol. -/
theorem decode_encodeCell (a : Fin A) :
    decodeCell (encodeCell a) (encodeCell_oneHot a) = a := by
  have hactive :
      encodeCell a (decodeCell (encodeCell a) (encodeCell_oneHot a)) = true :=
    decodeCell_active (encodeCell a) (encodeCell_oneHot a)
  exact of_decide_eq_true hactive

/-- A complete finite tableau, with time, tape position, and alphabet axes. -/
abbrev Tableau (time cells alphabet : ℕ) :=
  Fin time → Fin cells → Fin alphabet

/-- Its Boolean Factor representation has one bit per possible cell symbol. -/
abbrev BooleanTableau (time cells alphabet : ℕ) :=
  Fin time → Fin cells → CellCode alphabet

/-- Encode every tableau cell independently and losslessly. -/
def encodeTableau {time cells alphabet : ℕ}
    (C : Tableau time cells alphabet) : BooleanTableau time cells alphabet :=
  fun t i => encodeCell (C t i)

/-- The exact one-hot invariant for every encoded tableau cell. -/
def TableauOneHot {time cells alphabet : ℕ}
    (B : BooleanTableau time cells alphabet) : Prop :=
  ∀ t i, OneHot (B t i)

/-- The canonical encoding always satisfies the one-hot invariant. -/
theorem encodeTableau_oneHot {time cells alphabet : ℕ}
    (C : Tableau time cells alphabet) :
    TableauOneHot (encodeTableau C) := by
  intro t i
  exact encodeCell_oneHot (C t i)

/-- Decode a tableau when every cell satisfies the one-hot invariant. -/
noncomputable def decodeTableau {time cells alphabet : ℕ}
    (B : BooleanTableau time cells alphabet)
    (h : TableauOneHot B) : Tableau time cells alphabet :=
  fun t i => decodeCell (B t i) (h t i)

/-- Tableau round-trip: encode then decode is exactly the identity. -/
theorem decode_encodeTableau {time cells alphabet : ℕ}
    (C : Tableau time cells alphabet) :
    decodeTableau (encodeTableau C) (encodeTableau_oneHot C) = C := by
  funext t
  funext i
  exact decode_encodeCell (C t i)

/-- Every active bit in a valid encoded tableau names its decoded symbol. -/
theorem decodeTableau_active {time cells alphabet : ℕ}
    (B : BooleanTableau time cells alphabet)
    (h : TableauOneHot B) (t : Fin time) (i : Fin cells) :
    B t i (decodeTableau B h t i) = true :=
  decodeCell_active (B t i) (h t i)

end BooleanFactor
end CookLevin
end M311
