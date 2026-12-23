import Mathlib

/-!
# M-311 Level 3: permutation-only mining cannot reduce work

A target-blind bijection of the nonce domain merely reorders the same candidates.
It preserves the exact number of target-meeting nonces in the complete domain.
This formalizes the boundary between scheduling improvements and a genuine
cryptanalytic improvement to SHA-256d.

The theorem does NOT rule out a shortcut exploiting non-random structure of
SHA-256d. Such a shortcut must be proved separately and tested against fresh
templates. It does rule out treating lane rotation, nonce permutation, or a
mere reordering of the same exhaustive domain as fewer required candidates.
-/

namespace M311
namespace Bitcoin
namespace CryptanalysisBaseline

/-- Nonces accepted by an arbitrary fixed target predicate. -/
abbrev Accepted (n : Nat) (accept : Fin n → Bool) :=
  { nonce : Fin n // accept nonce = true }

/-- The accepted nonces seen after applying a bijective target-blind reordering. -/
abbrev PermutedAccepted (n : Nat) (accept : Fin n → Bool)
    (order : Fin n ≃ Fin n) :=
  { nonce : Fin n // accept (order nonce) = true }

/-- Pulling back an acceptance predicate along a permutation is bijective
    with the original accepted set. -/
def acceptedPermutationEquiv
    (n : Nat) (accept : Fin n → Bool) (order : Fin n ≃ Fin n) :
    PermutedAccepted n accept order ≃ Accepted n accept where
  toFun x := ⟨order x.1, x.2⟩
  invFun x := ⟨order.symm x.1, by simpa using x.2⟩
  left_inv x := by simp
  right_inv x := by simp

/-- Exact hit-count invariance: a bijective nonce reordering cannot create
    additional valid nonces or remove existing valid nonces. -/
theorem permutation_preserves_valid_nonce_count
    (n : Nat) (accept : Fin n → Bool) (order : Fin n ≃ Fin n) :
    Fintype.card (PermutedAccepted n accept order) =
      Fintype.card (Accepted n accept) :=
  Fintype.card_congr (acceptedPermutationEquiv n accept order)

/-- The zero-hit case is also invariant under every nonce permutation. -/
theorem permutation_preserves_no_hit
    (n : Nat) (accept : Fin n → Bool) (order : Fin n ≃ Fin n)
    (h : Fintype.card (Accepted n accept) = 0) :
    Fintype.card (PermutedAccepted n accept order) = 0 := by
  rw [permutation_preserves_valid_nonce_count]
  exact h

/-- The positive-hit case is invariant under every nonce permutation. -/
theorem permutation_preserves_existing_hit
    (n : Nat) (accept : Fin n → Bool) (order : Fin n ≃ Fin n)
    (h : 0 < Fintype.card (Accepted n accept)) :
    0 < Fintype.card (PermutedAccepted n accept order) := by
  rw [permutation_preserves_valid_nonce_count]
  exact h

end CryptanalysisBaseline
end Bitcoin
end M311
