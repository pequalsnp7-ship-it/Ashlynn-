import M311_Bitcoin_Structured_Header

/-!
# Exact 80-byte Bitcoin header serialization

The previous-block and Merkle-root arrays are represented in wire byte order.
The four UInt32-valued fields and the nonce are serialized least-significant
byte first, as required by the Bitcoin block-header wire format.

This module defines the byte-level map. It does not implement SHA-256d or prove
equivalence to Bitcoin Core; those remain separate refinement obligations.
-/

namespace M311
namespace Bitcoin
namespace HeaderSerialization

open HeaderModel

/-- Extract byte j (0 = least-significant byte) from a natural number. -/
def littleEndianByte (word : Nat) (j : Fin 4) : UInt8 :=
  UInt8.ofNat ((word / 2 ^ (8 * j.val)) % 256)

/-- Serialize the structured header as exactly 80 indexed wire bytes. -/
def serialize (h : HeaderFields) (i : Fin 80) : UInt8 :=
  if h0 : i.val < 4 then
    littleEndianByte h.version.toNat ⟨i.val, h0⟩
  else if h1 : i.val < 36 then
    h.previousBlock ⟨i.val - 4, by omega⟩
  else if h2 : i.val < 68 then
    h.merkleRoot ⟨i.val - 36, by omega⟩
  else if h3 : i.val < 72 then
    littleEndianByte h.timestamp.toNat ⟨i.val - 68, by omega⟩
  else if h4 : i.val < 76 then
    littleEndianByte h.nBits.toNat ⟨i.val - 72, by omega⟩
  else
    littleEndianByte h.nonce.val ⟨i.val - 76, by omega⟩

/-- The serialized representation has 80 byte positions by construction. -/
theorem serialized_header_has_80_bytes (h : HeaderFields) :
    ∀ i : Fin 80, ∃ b : UInt8, serialize h i = b := by
  intro i
  exact ⟨serialize h i, rfl⟩

/-- Header byte positions 0 through 3 encode the version field. -/
theorem version_byte_region (h : HeaderFields) (i : Fin 80)
    (hi : i.val < 4) :
    serialize h i = littleEndianByte h.version.toNat ⟨i.val, hi⟩ := by
  simp [serialize, hi]

/-- Header byte positions 4 through 35 encode previous-block bytes. -/
theorem previous_block_byte_region (h : HeaderFields) (i : Fin 80)
    (hlo : 4 ≤ i.val) (hhi : i.val < 36) :
    serialize h i = h.previousBlock ⟨i.val - 4, by omega⟩ := by
  simp [serialize, Nat.not_lt.mpr hlo, hhi]

/-- Header byte positions 36 through 67 encode Merkle-root bytes. -/
theorem merkle_root_byte_region (h : HeaderFields) (i : Fin 80)
    (hlo : 36 ≤ i.val) (hhi : i.val < 68) :
    serialize h i = h.merkleRoot ⟨i.val - 36, by omega⟩ := by
  simp [serialize, Nat.not_lt.mpr (by omega : 4 ≤ i.val),
    Nat.not_lt.mpr hlo, hhi]

/-- Header byte positions 68 through 71 encode the timestamp little-endian. -/
theorem timestamp_byte_region (h : HeaderFields) (i : Fin 80)
    (hlo : 68 ≤ i.val) (hhi : i.val < 72) :
    serialize h i =
      littleEndianByte h.timestamp.toNat ⟨i.val - 68, by omega⟩ := by
  have hnot4 : ¬ i.val < 4 := by omega
  have hnot36 : ¬ i.val < 36 := by omega
  have hnot68 : ¬ i.val < 68 := by omega
  simp [serialize, hnot4, hnot36, hnot68, hhi]

/-- Header byte positions 72 through 75 encode nBits little-endian. -/
theorem nBits_byte_region (h : HeaderFields) (i : Fin 80)
    (hlo : 72 ≤ i.val) (hhi : i.val < 76) :
    serialize h i =
      littleEndianByte h.nBits.toNat ⟨i.val - 72, by omega⟩ := by
  have hnot4 : ¬ i.val < 4 := by omega
  have hnot36 : ¬ i.val < 36 := by omega
  have hnot68 : ¬ i.val < 68 := by omega
  have hnot72 : ¬ i.val < 72 := by omega
  simp [serialize, hnot4, hnot36, hnot68, hnot72, hhi]

/-- Header byte positions 76 through 79 encode the nonce little-endian. -/
theorem nonce_byte_region (h : HeaderFields) (i : Fin 80)
    (hlo : 76 ≤ i.val) :
    serialize h i =
      littleEndianByte h.nonce.val ⟨i.val - 76, by omega⟩ := by
  have hnot4 : ¬ i.val < 4 := by omega
  have hnot36 : ¬ i.val < 36 := by omega
  have hnot68 : ¬ i.val < 68 := by omega
  have hnot72 : ¬ i.val < 72 := by omega
  have hnot76 : ¬ i.val < 76 := by omega
  simp [serialize, hnot4, hnot36, hnot68, hnot72, hnot76]

/-- Nonce rolling changes only the four nonce-byte positions in serialization. -/
theorem nonce_roll_preserves_prefix (h : HeaderFields) (n : Nonce)
    (i : Fin 80) (hi : i.val < 76) :
    serialize (withNonce h n) i = serialize h i := by
  by_cases h0 : i.val < 4
  · simp [serialize, h0, withNonce]
  · by_cases h1 : i.val < 36
    · simp [serialize, h0, h1, withNonce]
    · by_cases h2 : i.val < 68
      · simp [serialize, h0, h1, h2, withNonce]
      · by_cases h3 : i.val < 72
        · simp [serialize, h0, h1, h2, h3, withNonce]
        · simp [serialize, h0, h1, h2, h3, hi, withNonce]

end HeaderSerialization
end Bitcoin
end M311
