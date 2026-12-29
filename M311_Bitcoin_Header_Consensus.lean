import Mathlib

namespace M311
namespace Bitcoin
namespace Consensus

/-!
Exact Bitcoin header and proof-of-work boundary.

Header serialization and compact-target decoding are formalized here using
fixed-width words and exact natural-number arithmetic. The hash is an explicit
input to ValidPoW: this module does NOT yet implement or prove SHA-256d itself.
The independent Python genesis-vector tests exercise the reference hash path.
-/

abbrev ByteVec (n : Nat) := Fin n → UInt8

/-- The six fields of an 80-byte Bitcoin block header. -/
structure Header80 where
  version : UInt32
  previousBlock : ByteVec 32
  merkleRoot : ByteVec 32
  timestamp : UInt32
  bits : UInt32
  nonce : UInt32

/-- The byte at little-endian position index in a 32-bit word. -/
def wordByte (word : UInt32) (index : Fin 4) : UInt8 :=
  UInt8.ofNat ((word.toNat / 256 ^ index.val) % 256)

/--
Consensus wire serialization: version, previous hash, Merkle root, timestamp,
nBits, and nonce. Every 32-bit scalar is serialized least-significant byte
first; the two 32-byte hash fields are already supplied in wire order.
-/
def serializeHeader (header : Header80) : ByteVec 80 :=
  fun i =>
    if h0 : i.val < 4 then
      wordByte header.version ⟨i.val, h0⟩
    else if h1 : i.val < 36 then
      header.previousBlock ⟨i.val - 4, by omega⟩
    else if h2 : i.val < 68 then
      header.merkleRoot ⟨i.val - 36, by omega⟩
    else if h3 : i.val < 72 then
      wordByte header.timestamp ⟨i.val - 68, by omega⟩
    else if h4 : i.val < 76 then
      wordByte header.bits ⟨i.val - 72, by omega⟩
    else
      wordByte header.nonce ⟨i.val - 76, by omega⟩

/-- Interpret digest bytes in Bitcoin's little-endian proof-of-work integer order. -/
def littleEndianInteger (digest : ByteVec 32) : Nat :=
  ∑ i in Finset.range 32, (digest ⟨i, by omega⟩).toNat * 256 ^ i

structure CompactTarget where
  target : Nat
  negative : Bool
  overflow : Bool
  deriving DecidableEq, Repr

def compactExponent (bits : UInt32) : Nat :=
  bits.toNat / 2 ^ 24

def compactMantissa (bits : UInt32) : Nat :=
  bits.toNat % 2 ^ 23

/-- Bitcoin Core SetCompact target decoding, including sign and overflow flags. -/
def decodeCompactTarget (bits : UInt32) : CompactTarget :=
  let exponent := compactExponent bits
  let mantissa := compactMantissa bits
  let target :=
    if exponent ≤ 3 then
      mantissa / 2 ^ (8 * (3 - exponent))
    else
      mantissa * 2 ^ (8 * (exponent - 3))
  let negative := mantissa != 0 && (bits.toNat / 2 ^ 23) % 2 == 1
  let overflow := mantissa != 0 &&
    (exponent > 34 ||
      (mantissa > 255 && exponent > 33) ||
      (mantissa > 65535 && exponent > 32))
  { target := target, negative := negative, overflow := overflow }

/-- Mainnet's proof-of-work limit, represented exactly as a natural number. -/
def mainnetPowLimit : Nat := 65535 * 2 ^ (8 * (29 - 3))

def compactTargetAdmissible (bits : UInt32) (powLimit : Nat) : Prop :=
  let decoded := decodeCompactTarget bits
  decoded.negative = false ∧
  decoded.overflow = false ∧
  0 < decoded.target ∧
  decoded.target ≤ powLimit

/-- Genesis nBits decodes to the exact mainnet proof-of-work limit. -/
theorem genesis_compact_target_exact :
    (decodeCompactTarget (UInt32.ofNat 0x1d00ffff)).target =
      mainnetPowLimit := by
  norm_num [decodeCompactTarget, compactExponent, compactMantissa,
    mainnetPowLimit]

theorem genesis_compact_target_flags :
    (decodeCompactTarget (UInt32.ofNat 0x1d00ffff)).negative = false ∧
    (decodeCompactTarget (UInt32.ofNat 0x1d00ffff)).overflow = false := by
  norm_num [decodeCompactTarget, compactExponent, compactMantissa]

/--
The hash function is explicit so this contract cannot silently assume a
particular implementation. It must be instantiated with SHA256(SHA256(header))
before this becomes an end-to-end SHA-256d proof.
-/
def ValidPoW
    (hash256d : Header80 → ByteVec 32)
    (powLimit : Nat)
    (header : Header80) : Prop :=
  compactTargetAdmissible header.bits powLimit ∧
  littleEndianInteger (hash256d header) ≤
    (decodeCompactTarget header.bits).target

theorem validPoW_hash_below_target
    {hash256d : Header80 → ByteVec 32}
    {powLimit : Nat} {header : Header80}
    (h : ValidPoW hash256d powLimit header) :
    littleEndianInteger (hash256d header) ≤
      (decodeCompactTarget header.bits).target := h.2

theorem validPoW_requires_admissible_compact_target
    {hash256d : Header80 → ByteVec 32}
    {powLimit : Nat} {header : Header80}
    (h : ValidPoW hash256d powLimit header) :
    compactTargetAdmissible header.bits powLimit := h.1

end Consensus
end Bitcoin
end M311
