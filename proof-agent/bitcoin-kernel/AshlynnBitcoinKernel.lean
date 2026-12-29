import Hash.Sha256.Api

/-!
Ashlynn NSIS Bitcoin SHA-256d consensus bridge.

The SHA-256 semantic theorem is imported from the pinned, dependency-free
Lean formalization of FIPS 180-4. This file composes that theorem twice and
binds the resulting digest to the exact 80-byte Bitcoin header serialization
and compact-target proof-of-work predicate.

No hash function is an unconstrained parameter in ValidPoW. The function used
there is the concrete Hash.Sha256.sha256 composed with itself.
-/

namespace Ashlynn
namespace M311
namespace BitcoinKernel

open Hash.Sha256

abbrev ByteVec (n : Nat) := Fin n → UInt8

structure Header80 where
  version : UInt32
  previousBlock : ByteVec 32
  merkleRoot : ByteVec 32
  timestamp : UInt32
  bits : UInt32
  nonce : UInt32

def wordByte (word : UInt32) (index : Fin 4) : UInt8 :=
  UInt8.ofNat ((word.toNat / 256 ^ index.val) % 256)

/-- Exact Bitcoin wire order: scalar words little-endian; hash fields as wire bytes. -/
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

/-- Materialize the fixed-width header as the 80-byte message passed to SHA-256d. -/
def headerBytes (header : Header80) : ByteArray :=
  ⟨Array.ofFn (serializeHeader header)⟩

/-- Concrete SHA-256d; no caller-supplied or abstract hash function. -/
def sha256d (message : ByteArray) : Digest 32 :=
  sha256 ((sha256 message).toByteArray)

/--
Universal SHA-256d refinement: both passes are the FIPS 180-4 function.
The inner digest is the exact 32-byte message supplied to the outer pass.
-/
theorem sha256d_spec (message : ByteArray) :
    (sha256d message).toList =
      Spec.sha256_bytes (Spec.sha256_bytes message.data.toList) := by
  have hOuter := sha256_spec ((sha256 message).toByteArray)
  have hInner : ((sha256 message).toByteArray).data.toList =
      Spec.sha256_bytes message.data.toList := by
    simpa [Digest.toByteArray, Digest.toList] using sha256_spec message
  simpa [sha256d, Digest.toList, hInner] using hOuter

/-- The exact serialized Bitcoin header is the SHA-256d input. -/
theorem bitcoin_header_sha256d_spec (header : Header80) :
    (sha256d (headerBytes header)).toList =
      Spec.sha256_bytes (Spec.sha256_bytes (headerBytes header).data.toList) :=
  sha256d_spec (headerBytes header)

structure CompactTarget where
  target : Nat
  negative : Bool
  overflow : Bool
  deriving DecidableEq, Repr

def compactExponent (bits : UInt32) : Nat :=
  bits.toNat / 2 ^ 24

def compactMantissa (bits : UInt32) : Nat :=
  bits.toNat % 2 ^ 23

/-- Bitcoin Core compact target decoding, retaining sign and overflow flags. -/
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

def mainnetPowLimit : Nat := 65535 * 2 ^ (8 * (29 - 3))

def compactTargetAdmissible (bits : UInt32) : Prop :=
  let decoded := decodeCompactTarget bits
  decoded.negative = false ∧
  decoded.overflow = false ∧
  0 < decoded.target ∧
  decoded.target ≤ mainnetPowLimit

/-- Bitcoin interprets the raw SHA-256 digest bytes as a little-endian integer. -/
def littleEndianBytesInteger (digest : List UInt8) : Nat :=
  (List.range 32).foldl
    (fun acc i => acc + (digest.getD i 0).toNat * 256 ^ i) 0

def littleEndianDigestInteger (digest : Digest 32) : Nat :=
  littleEndianBytesInteger digest.toList

/--
Actual Bitcoin proof-of-work predicate. It uses the concrete SHA-256d
implementation above, exact header serialization, and compact target decoding.
-/
def ValidPoW (header : Header80) : Prop :=
  compactTargetAdmissible header.bits ∧
  littleEndianDigestInteger (sha256d (headerBytes header)) ≤
    (decodeCompactTarget header.bits).target

/-- End-to-end digest theorem for every 80-byte Bitcoin header. -/
theorem bitcoin_header_hash_is_fips_sha256d (header : Header80) :
    (sha256d (headerBytes header)).toList =
      Spec.sha256_bytes (Spec.sha256_bytes (headerBytes header).data.toList) :=
  bitcoin_header_sha256d_spec header

/-- A valid header's target comparison is on the actual SHA-256d digest. -/
theorem validPoW_checks_concrete_sha256d (header : Header80)
    (h : ValidPoW header) :
    littleEndianDigestInteger (sha256d (headerBytes header)) ≤
      (decodeCompactTarget header.bits).target :=
  h.2

/-- The accepted proof-of-work comparison is exactly on the FIPS-defined
double-SHA-256 output, interpreted in Bitcoin little-endian integer order. -/
theorem validPoW_checks_fips_sha256d (header : Header80)
    (h : ValidPoW header) :
    littleEndianBytesInteger
      (Spec.sha256_bytes (Spec.sha256_bytes (headerBytes header).data.toList)) ≤
        (decodeCompactTarget header.bits).target := by
  have hBound := h.2
  change littleEndianBytesInteger (sha256d (headerBytes header)).toList ≤
    (decodeCompactTarget header.bits).target at hBound
  rw [bitcoin_header_sha256d_spec header] at hBound
  exact hBound

/-- Validity also enforces Bitcoin's compact-target sign, overflow and range checks. -/
theorem validPoW_requires_admissible_target (header : Header80)
    (h : ValidPoW header) :
    compactTargetAdmissible header.bits :=
  h.1

#print axioms sha256d_spec
#print axioms bitcoin_header_sha256d_spec
#print axioms bitcoin_header_hash_is_fips_sha256d
#print axioms validPoW_checks_concrete_sha256d
#print axioms validPoW_checks_fips_sha256d
#print axioms validPoW_requires_admissible_target

end BitcoinKernel
end M311
end Ashlynn
