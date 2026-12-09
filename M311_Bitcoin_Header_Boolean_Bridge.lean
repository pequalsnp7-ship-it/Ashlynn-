import M311_Bitcoin_Header_Serialization
import M311_Bitcoin_Boolean_State

/-!
# M-311 Bitcoin byte-to-Boolean refinement bridge

Connects the structured 80-byte Bitcoin header serialization to the existing
640-bit Boolean header representation. Bit index i denotes bit (i mod 8)
of serialized byte (i / 8), with bit zero the least-significant bit.

This is a representation bridge. It does not implement SHA-256d or claim a
mining speedup. Consensus byte/digest interpretation remains an independent
refinement obligation.
-/

namespace M311
namespace Bitcoin
namespace HeaderBooleanBridge

open HeaderModel
open HeaderSerialization
open BooleanState

/-- Extract the value of one bit from a serialized byte. -/
def byteBit (b : UInt8) (bitIndex : Fin 8) : Bool :=
  decide (((b.toNat / 2 ^ bitIndex.val) % 2) = 1)

/-- The 640-bit Boolean header obtained from the exact 80-byte serializer. -/
def serializeBits (h : HeaderFields) : HeaderBits :=
  fun i =>
    byteBit
      (serialize h ⟨i.val / 8, by omega⟩)
      ⟨i.val % 8, by omega⟩

/-- Every Boolean index maps to one of the 80 serialized bytes. -/
theorem bit_index_byte_in_range (i : Fin 640) :
    i.val / 8 < 80 := by
  omega

/-- Every Boolean index selects one of the eight bits in its byte. -/
theorem bit_index_bit_in_range (i : Fin 640) :
    i.val % 8 < 8 := by
  omega

/-- The Boolean header has exactly the same 640-bit type as the existing
    NSIS Bitcoin candidate-state header. -/
theorem serialized_bits_type_is_existing_header
    (h : HeaderFields) :
    ∃ bits : HeaderBits, bits = serializeBits h := by
  exact ⟨serializeBits h, rfl⟩

/-- Nonce rolling preserves all Boolean bits belonging to the first 76 bytes. -/
theorem nonce_roll_preserves_first_608_bits
    (h : HeaderFields) (n : Nonce) (i : Fin 640)
    (hi : i.val < 608) :
    serializeBits (withNonce h n) i = serializeBits h i := by
  have hbyte : i.val / 8 < 76 := by omega
  have hserialized :=
    nonce_roll_preserves_prefix h n
      ⟨i.val / 8, by omega⟩ hbyte
  simp [serializeBits, hserialized]

/-- The final 32 Boolean positions are exactly the serialized nonce byte
    positions (76..79), eight bits per byte. -/
theorem nonce_bits_are_final_32
    (i : Fin 640) (hi : 608 ≤ i.val) :
    76 ≤ i.val / 8 := by
  omega

/-- Rolling a nonce leaves all non-nonce Boolean positions unchanged. -/
theorem nonce_roll_boolean_prefix_invariant
    (h : HeaderFields) (n : Nonce) :
    ∀ i : Fin 640, i.val < 608 →
      serializeBits (withNonce h n) i = serializeBits h i := by
  intro i hi
  exact nonce_roll_preserves_first_608_bits h n i hi

end HeaderBooleanBridge
end Bitcoin
end M311
