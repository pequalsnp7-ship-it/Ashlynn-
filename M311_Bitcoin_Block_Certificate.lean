import Mathlib

namespace M311
namespace Bitcoin
namespace BlockCertificate

/-!
# Bitcoin block-header serialization boundary

This module proves the fixed-width 80-byte layout used by Bitcoin headers.
It deliberately does not claim to implement SHA-256d or to prove that the
M-311 engine finds a target-meeting header. Those are separate obligations.
-/

abbrev ByteVector (n : Nat) := Fin n → UInt8

def bytesToList {n : Nat} (xs : ByteVector n) : List UInt8 :=
  List.ofFn xs

theorem bytesToList_length {n : Nat} (xs : ByteVector n) :
    (bytesToList xs).length = n := by
  simp [bytesToList]

structure HeaderFields where
  version : ByteVector 4
  previousBlockHash : ByteVector 32
  merkleRoot : ByteVector 32
  time : ByteVector 4
  nBits : ByteVector 4
  nonce : ByteVector 4

/-- The six serialized fields in consensus header order. -/
def serializeHeader (h : HeaderFields) : List UInt8 :=
  bytesToList h.version ++
  bytesToList h.previousBlockHash ++
  bytesToList h.merkleRoot ++
  bytesToList h.time ++
  bytesToList h.nBits ++
  bytesToList h.nonce

/-- Every serialized Bitcoin block header has exactly 80 bytes. -/
theorem serializeHeader_length (h : HeaderFields) :
    (serializeHeader h).length = 80 := by
  simp [serializeHeader, bytesToList]


/--
Bitcoin interprets the 32 digest bytes as a little-endian integer for the
proof-of-work comparison. SHA-256's displayed hexadecimal digest is conventionally
written in the opposite visual order; this function makes consensus byte order
explicit. The first byte in the raw digest is the least-significant byte.
-/
def littleEndianBytesToNat : List UInt8 → Nat
  | [] => 0
  | b :: rest => b.toNat + 256 * littleEndianBytesToNat rest

/-- The first two bytes demonstrate the least-significant-byte-first rule. -/
theorem little_endian_two_byte_example :
    littleEndianBytesToNat [UInt8.ofNat 1, UInt8.ofNat 2] = 513 := by
  norm_num [littleEndianBytesToNat]

/-- Appending one raw digest byte multiplies the tail's value by 256. -/
theorem little_endian_cons (b : UInt8) (rest : List UInt8) :
    littleEndianBytesToNat (b :: rest) =
      b.toNat + 256 * littleEndianBytesToNat rest := rfl

/-- A certificate records a computed digest as a 256-bit unsigned integer. -/
structure TargetCertificate where
  digest : BitVec 256
  target : Nat

/-- The exact inclusive proof-of-work comparison. -/
def targetAccepted (c : TargetCertificate) : Prop :=
  c.digest.toNat ≤ c.target

theorem targetAccepted_iff (c : TargetCertificate) :
    targetAccepted c ↔ c.digest.toNat ≤ c.target := Iff.rfl

theorem targetAccepted_sound (c : TargetCertificate)
    (h : targetAccepted c) : c.digest.toNat ≤ c.target := h

theorem targetAccepted_complete (c : TargetCertificate)
    (h : c.digest.toNat ≤ c.target) : targetAccepted c := h

/--
The current formal boundary: an engine-produced certificate is only a
consensus hit after its independently computed digest satisfies the target.
The SHA-256d implementation and the M-311 reachability theorem are not
assumed by this module.
-/
structure VerifiedHeaderHit where
  fields : HeaderFields
  certificate : TargetCertificate
  accepted : targetAccepted certificate

theorem verified_hit_meets_target (hit : VerifiedHeaderHit) :
    hit.certificate.digest.toNat ≤ hit.certificate.target :=
  hit.accepted

end BlockCertificate
end Bitcoin
end M311
