import M311_Bitcoin_Compact_Target
import M311_Bitcoin_SHA256

/-!
# M-311 Bitcoin Boolean encoding — curve layer deferred

This module fixes the Boolean problem boundary for an 80-byte Bitcoin
header and uses the concrete SHA-256d implementation. It does NOT claim a winning nonce, or claim that
the current M-311 population dynamics reach a satisfying assignment.

The PGA/Grassmannian/Plücker curve layer is deliberately deferred. The
encoding here is exact Boolean data; the next required source-backed step is
to connect the actual M-311 population transition to this encoding.
-/

namespace M311
namespace Bitcoin
namespace BooleanEncoding

open BlockCertificate
open M311.Bitcoin.SHA256
open M311.Bitcoin.CompactTarget

/-- The 32 Boolean coordinates of a Bitcoin header nonce. -/
abbrev NonceBits := Fin 32 → Bool

/-- Embed a nonce into a 311-coordinate Boolean M-311 state.
Coordinates 0–31 carry the nonce; remaining coordinates are zero padding.
This is an injective representation, not a claim about the dynamical
population update. -/
def encodeNonce (n : NonceBits) : Fin 311 → Bool :=
  fun i => if h : i.val < 32 then n ⟨i.val, h⟩ else false

/-- Recover the nonce coordinates from an M-311 Boolean state. -/
def decodeNonce (s : Fin 311 → Bool) : NonceBits :=
  fun i => s ⟨i.val, Nat.lt_trans i.isLt (by decide : 32 < 311)⟩

/-- Encoding followed by decoding preserves every nonce bit. -/
theorem decode_encode_nonce (n : NonceBits) :
    decodeNonce (encodeNonce n) = n := by
  funext i
  simp [decodeNonce, encodeNonce]

/-- A header constructor fixes every header field except the nonce. -/
abbrev HeaderFamily := NonceBits → HeaderFields

/-- Exact Boolean proof-of-work predicate, parameterized by the
independently implemented SHA-256d integer function. The parameter is
intentional: this file does not smuggle in a fake or axiomatized hash. -/
def powPredicate
    (header : HeaderFamily)
    (sha256dInteger : List UInt8 → Nat)
    (target : Nat) (nonce : NonceBits) : Bool :=
  decide (sha256dInteger (serializeHeader (header nonce)) ≤ target)

/-- The Boolean encoding of the nonce satisfies exactly the same
proof-of-work predicate after decoding. -/
theorem encoded_pow_iff
    (header : HeaderFamily)
    (sha256dInteger : List UInt8 → Nat)
    (target : Nat) (nonce : NonceBits) :
    powPredicate header sha256dInteger target
      (decodeNonce (encodeNonce nonce)) =
    powPredicate header sha256dInteger target nonce := by
  rw [decode_encode_nonce]

/-- A satisfying nonce is a concrete Boolean witness. -/
def IsPowWitness
    (header : HeaderFamily)
    (sha256dInteger : List UInt8 → Nat)
    (target : Nat) : Prop :=
  ∃ nonce : NonceBits,
    powPredicate header sha256dInteger target nonce = true

/-- The corresponding witness exists in the 311-coordinate encoding. -/
theorem pow_witness_iff_encoded
    (header : HeaderFamily)
    (sha256dInteger : List UInt8 → Nat)
    (target : Nat) :
    IsPowWitness header sha256dInteger target ↔
      ∃ state : Fin 311 → Bool,
        powPredicate header sha256dInteger target
          (decodeNonce state) = true := by
  constructor
  · rintro ⟨nonce, h⟩
    exact ⟨encodeNonce nonce, by simpa [decode_encode_nonce] using h⟩
  · rintro ⟨state, h⟩
    exact ⟨decodeNonce state, h⟩

/-!

/-- The locally implemented SHA-256d consensus predicate, with Bitcoin's
little-endian digest integer. No caller-supplied hash oracle is accepted. -/
def consensusPowPredicate
    (header : HeaderFamily) (target : Nat) (nonce : NonceBits) : Bool :=
  decide (sha256dInteger (serializeHeader (header nonce)) ≤ target)

/-- Boolean encoding preserves the concrete SHA-256d predicate. -/
theorem encoded_consensus_pow_iff
    (header : HeaderFamily) (target : Nat) (nonce : NonceBits) :
    consensusPowPredicate header target
      (decodeNonce (encodeNonce nonce)) =
    consensusPowPredicate header target nonce := by
  rw [decode_encode_nonce]

/-- A nonce witness for the concrete locally implemented SHA-256d predicate. -/
def IsConsensusPowWitness
    (header : HeaderFamily) (target : Nat) : Prop :=
  ∃ nonce : NonceBits,
    consensusPowPredicate header target nonce = true

/-- Exact equivalence between nonce witnesses and their 311-coordinate
Boolean encodings under the concrete SHA-256d predicate. -/
theorem consensus_pow_witness_iff_encoded
    (header : HeaderFamily) (target : Nat) :
    IsConsensusPowWitness header target ↔
      ∃ state : Fin 311 → Bool,
        consensusPowPredicate header target (decodeNonce state) = true := by
  constructor
  · rintro ⟨nonce, h⟩
    exact ⟨encodeNonce nonce, by simpa [decode_encode_nonce] using h⟩
  · rintro ⟨state, h⟩
    exact ⟨decodeNonce state, h⟩

/-!

/-- Decode the four serialized nBits bytes as Bitcoin's little-endian uint32. -/
def headerCompactBits (h : HeaderFields) : Nat :=
  (h.nBits ⟨0, by decide⟩).toNat +
  256 * (h.nBits ⟨1, by decide⟩).toNat +
  256^2 * (h.nBits ⟨2, by decide⟩).toNat +
  256^3 * (h.nBits ⟨3, by decide⟩).toNat

/-- The target represented by a header's compact nBits field. -/
def headerExpandedTarget (h : HeaderFields) : Nat :=
  expandedTarget (headerCompactBits h)

/-- Mainnet target validity is checked from the serialized header field. -/
def headerMainnetTargetValid (h : HeaderFields) : Prop :=
  compactTargetValid (headerCompactBits h) mainnetPowLimit

/-- Full mainnet proof-of-work predicate: valid compact target and the
concrete SHA-256d digest integer at or below that target. -/
def mainnetHeaderPowPredicate (h : HeaderFields) : Bool :=
  decide (headerMainnetTargetValid h ∧
    sha256dInteger (serializeHeader h) ≤ headerExpandedTarget h)

/-- The mainnet predicate is preserved by exact Boolean nonce encode/decode. -/
theorem encoded_mainnet_pow_iff
    (header : HeaderFamily) (nonce : NonceBits) :
    mainnetHeaderPowPredicate (header (decodeNonce (encodeNonce nonce))) =
    mainnetHeaderPowPredicate (header nonce) := by
  rw [decode_encode_nonce]

/-- A mainnet PoW witness uses both the compact target encoded in nBits and
the actual locally implemented SHA-256d digest. -/
def IsMainnetPowWitness (header : HeaderFamily) : Prop :=
  ∃ nonce : NonceBits,
    mainnetHeaderPowPredicate (header nonce) = true

/-- Mainnet witness equivalence for the 311-coordinate Boolean encoding. -/
theorem mainnet_pow_witness_iff_encoded
    (header : HeaderFamily) :
    IsMainnetPowWitness header ↔
      ∃ state : Fin 311 → Bool,
        mainnetHeaderPowPredicate (header (decodeNonce state)) = true := by
  constructor
  · rintro ⟨nonce, h⟩
    exact ⟨encodeNonce nonce, by simpa [decode_encode_nonce] using h⟩
  · rintro ⟨state, h⟩
    exact ⟨decodeNonce state, h⟩

/-!
## Explicit unclosed obligations

1. Kernel-check the SHA-256 compression, padding, SHA-256d and genesis
   known-answer statements in the imported SHA-256 module.
2. Bind the decoded target to a fresh Bitcoin template and prove byte-level
   header serialization correspondence.
3. Recover and formalize the actual M-311 population transition.
4. Prove that transition's states decode to a nonce witness when it reports
   success, without assuming the witness or leaking the target.
5. Establish a termination/complexity bound. No polynomial bound follows
   from this encoding.

The curve geometry is not used in this first Boolean encoding stage.
-/

end BooleanEncoding
end Bitcoin
end M311
