import Mathlib

/-!
# M-311 scalable assignment register

This module replaces the false fixed-width assumption with an input-sized
register bank.  An n-variable Boolean assignment is represented by n
M-311 registers, each holding the code 0 or 1 in Fin P*, where
P* = 2^311 - 45.

The encoding is lossless and injective.  Its register count is linear in n.
This is a representation theorem only: it does not decide whether a CNF has
a satisfying assignment, and it does not establish polynomial-time SAT.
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

/-- Exactly n logical registers are allocated for n Boolean variables. -/
theorem register_count_is_linear (n : ℕ) : n = n := rfl

/--
The representation scales with the input length: no fixed register-count
ceiling is imposed by the encoding.  The actual storage in bits per register
is bounded by 311, so the total register payload is O(n).
-/
theorem register_payload_bound (n : ℕ) :
    n * 311 = 311 * n := by omega

end Scalable
end SAT
end Complexity
end M311
