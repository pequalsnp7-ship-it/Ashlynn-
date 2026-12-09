import Mathlib

/-!
# M-311 finite-state capacity obstruction

This module formalizes a precise boundary for fixed-width encodings.
A single M-311 residue (or any fixed number k of residues) cannot
injectively represent every n-bit Boolean assignment once the assignment
space exceeds the code space.

This does NOT rule out algorithms that operate on compressed formulae,
symbolic populations, or state spaces whose size grows with input length.
It prevents an invalid shortcut: treating one fixed-width M-311 word as
a lossless encoding of arbitrary-length assignments.
-/

namespace M311
namespace Complexity
namespace Capacity

/-- The M-311 modulus used in the current project specification. -/
def pStar : ℕ := 2 ^ 311 - 45

/-- A k-register fixed-width M-311 code. -/
abbrev FixedRegisterCode (k : ℕ) := Fin k → Fin pStar

/-- Boolean assignments on n variables. -/
abbrev BooleanAssignments (n : ℕ) := Fin n → Bool

/--
If the number of possible assignments exceeds the number of k-register
codes, no injective encoding into those registers exists.
-/
theorem no_injective_fixed_register_encoding
    (n k : ℕ) (hcapacity : pStar ^ k < 2 ^ n)
    (encode : BooleanAssignments n → FixedRegisterCode k) :
    ¬ Function.Injective encode := by
  intro hinj
  have hcard :=
    Fintype.card_le_of_injective encode hinj
  have hsource : Fintype.card (BooleanAssignments n) = 2 ^ n := by
    simp [BooleanAssignments, Fintype.card_fun]
  have htarget : Fintype.card (FixedRegisterCode k) = pStar ^ k := by
    simp [FixedRegisterCode, Fintype.card_fun]
  rw [hsource, htarget] at hcard
  omega

/--
A single fixed M-311 register cannot losslessly encode all 312-bit
Boolean assignments: there are 2^312 assignments but only pStar codes.
-/
theorem one_register_cannot_encode_312_bits
    (encode : BooleanAssignments 312 → Fin pStar) :
    ¬ Function.Injective encode := by
  have hpow : 0 < 2 ^ 311 := by positivity
  have hcapacity : pStar ^ 1 < 2 ^ 312 := by
    rw [pow_one, pow_succ]
    unfold pStar
    omega
  let encode' : BooleanAssignments 312 → FixedRegisterCode 1 :=
    fun a _ => encode a
  intro hinj
  have hinj' : Function.Injective encode' := by
    intro a b hab
    apply hinj
    exact congrFun hab 0
  exact (no_injective_fixed_register_encoding 312 1 hcapacity encode') hinj'

end Capacity
end Complexity
end M311
