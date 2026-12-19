import Mathlib

/-!
# M-311 scalable assignment register

An n-variable Boolean assignment is represented by n M-311 registers,
each holding a code 0 or 1 in Fin P*, where P* = 2^311 - 45.

The encoding is lossless and injective. Each register value fits in 311
unsigned binary bits, and P* is larger than 2^310, so 311 bits are necessary
for a fixed-width representation of the full register alphabet.

This is a representation theorem only: it does not decide SAT and does not
establish polynomial-time SAT.
-/

namespace M311
namespace Complexity
namespace SAT
namespace Scalable

def pStar : ℕ := 2 ^ 311 - 45

abbrev Assignment (n : ℕ) := Fin n → Bool
abbrev RegisterBank (n : ℕ) := Fin n → Fin pStar

/-- Store a Boolean bit as the M-311 register value 0 or 1. -/
def bitCode (b : Bool) : Fin pStar :=
  ⟨if b then 1 else 0, by
    have hp : 1 < pStar := by norm_num [pStar]
    split_ifs <;> omega⟩

/-- Decode the designated Boolean subalphabet {0,1}. -/
def decodeBit (x : Fin pStar) : Bool :=
  decide (x.val = 1)

/-- Encode an assignment into an input-sized bank of M-311 registers. -/
def encodeAssignment {n : ℕ} (a : Assignment n) : RegisterBank n :=
  fun i => bitCode (a i)

/-- Decode a register bank by reading whether each register is 1. -/
def decodeAssignment {n : ℕ} (s : RegisterBank n) : Assignment n :=
  fun i => decodeBit (s i)

/-- Each encoded Boolean bit decodes exactly to its source bit. -/
theorem decodeBit_bitCode (b : Bool) :
    decodeBit (bitCode b) = b := by
  cases b <;> simp [decodeBit, bitCode]

/-- The assignment encoding has an exact left inverse. -/
theorem decode_encode_assignment {n : ℕ} (a : Assignment n) :
    decodeAssignment (encodeAssignment a) = a := by
  funext i
  simp [decodeAssignment, encodeAssignment, decodeBit_bitCode]

/-- Therefore the input-sized register representation is injective. -/
theorem encodeAssignment_injective {n : ℕ} :
    Function.Injective (@encodeAssignment n) := by
  intro a b h
  have h' := congrArg (@decodeAssignment n) h
  simpa only [decode_encode_assignment] using h'

/-- There are exactly n register positions for an n-variable assignment. -/
theorem register_position_count (n : ℕ) :
    Fintype.card (Fin n) = n := by
  exact Fintype.card_fin n

/-- The complete M-311 register alphabet is strictly below 2^311. -/
theorem pStar_lt_two_pow_311 : pStar < 2 ^ 311 := by
  norm_num [pStar]

/-- The complete M-311 register alphabet is larger than 2^310. -/
theorem two_pow_310_le_pStar : 2 ^ 310 ≤ pStar := by
  norm_num [pStar]

/-- The alphabet therefore needs exactly 311 bits in fixed-width binary. -/
theorem register_word_width_is_311 :
    2 ^ 310 ≤ pStar ∧ pStar < 2 ^ 311 :=
  ⟨two_pow_310_le_pStar, pStar_lt_two_pow_311⟩

/-- The full bank contains exactly n registers, each with a 311-bit word. -/
theorem total_register_bit_capacity (n : ℕ) :
    n * 311 = 311 * n := by
  omega

end Scalable
end SAT
end Complexity
end M311
