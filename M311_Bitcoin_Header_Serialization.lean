import Mathlib

/-!
  Ashlynn M-311 Bitcoin header serialization contract.

  This module formalizes the canonical 80-byte header layout:
  version || previous-block hash || merkle root || timestamp || nBits || nonce.

  Four 32-bit scalar fields are serialized little-endian. The two 32-byte
  hash fields are already supplied in wire order and are copied byte-for-byte.
  This is a serialization contract, not a claim that M-311 finds proof-of-work.
-/

namespace Ashlynn.M311.Bitcoin

/-- A 32-bit word encoded as four bytes in Bitcoin's little-endian wire order. -/
def wordLE (w : Nat) : List UInt8 :=
  [ UInt8.ofNat (w % 256)
  , UInt8.ofNat ((w / 256) % 256)
  , UInt8.ofNat ((w / 65536) % 256)
  , UInt8.ofNat ((w / 16777216) % 256)
  ]

theorem wordLE_length (w : Nat) : (wordLE w).length = 4 := by
  rfl

/-- The six independently typed fields of an 80-byte Bitcoin block header. -/
structure Header where
  version : Nat
  previousBlockHashWire : List UInt8
  merkleRootWire : List UInt8
  timestamp : Nat
  nBits : Nat
  nonce : Nat
  deriving Repr

/-- Canonical Bitcoin header serialization, preserving the six field boundaries. -/
def serialize (h : Header) : List UInt8 :=
  wordLE h.version
    ++ h.previousBlockHashWire
    ++ h.merkleRootWire
    ++ wordLE h.timestamp
    ++ wordLE h.nBits
    ++ wordLE h.nonce

/--
If all four scalar fields fit in 32 bits and both hash fields contain
exactly 32 wire-order bytes, serialization is exactly 80 bytes:
4 + 32 + 32 + 4 + 4 + 4.
-/
theorem serialize_length_80 (h : Header)
    (hv : h.version < 2^32)
    (ht : h.timestamp < 2^32)
    (hb : h.nBits < 2^32)
    (hn : h.nonce < 2^32)
    (hprev : h.previousBlockHashWire.length = 32)
    (hmerkle : h.merkleRootWire.length = 32) :
    (serialize h).length = 80 := by
  simp [serialize, wordLE, List.length_append]
  omega

/-- The first scalar field is the version encoded in little-endian order. -/
theorem version_encoding_is_little_endian (w : Nat) :
    wordLE w =
      [ UInt8.ofNat (w % 256)
      , UInt8.ofNat ((w / 256) % 256)
      , UInt8.ofNat ((w / 65536) % 256)
      , UInt8.ofNat ((w / 16777216) % 256) ] := by
  rfl

/-- Serialization concatenates the six fields in Bitcoin consensus order. -/
theorem serialization_field_order (h : Header) :
    serialize h =
      wordLE h.version
        ++ h.previousBlockHashWire
        ++ h.merkleRootWire
        ++ wordLE h.timestamp
        ++ wordLE h.nBits
        ++ wordLE h.nonce := by
  rfl

end Ashlynn.M311.Bitcoin
