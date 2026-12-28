import M311_Bitcoin_Header_Serialization
import LeanSha256

/-!
Bitcoin SHA-256d bridge.

The digest is computed by two applications of the pure-Lean SHA-256
implementation. Bitcoin's displayed block hash is the reverse of the
32 digest bytes. The independent consensus target predicate is kept
separate from the M-311 controller state.
-/ 

namespace Ashlynn.M311.Bitcoin

/-- Double SHA-256, exactly as used for a Bitcoin block header. -/
def sha256d (input : ByteArray) : ByteArray :=
  LeanSha256.hash (LeanSha256.hash input)

/-- SHA256d applied to the canonical serialized 80-byte header. -/
def headerSha256d (h : Header) : ByteArray :=
  sha256d (ByteArray.mk (serialize h).toArray)

/-- Bitcoin's conventional displayed block-hash byte order. -/
def displayedBlockHash (h : Header) : ByteArray :=
  ByteArray.mk (headerSha256d h).data.reverse

theorem sha256d_digest_size (input : ByteArray) :
    (sha256d input).size = 32 := by
  simp [sha256d, LeanSha256.hash_size_eq_32]

theorem header_sha256d_digest_size (h : Header) :
    (headerSha256d h).size = 32 := by
  exact sha256d_digest_size _

/-- Bitcoin mainnet genesis header, with scalar fields represented as Nat. -/
def genesisHeader : Header where
  version := 1
  previousBlockHashWire := List.replicate 32 0
  merkleRootWire := [
    0x3b, 0xa3, 0xed, 0xfd, 0x7a, 0x7b, 0x12, 0xb2,
    0x7a, 0xc7, 0x2c, 0x3e, 0x67, 0x76, 0x8f, 0x61,
    0x7f, 0xc8, 0x1b, 0xc3, 0x88, 0x8a, 0x51, 0x32,
    0x3a, 0x9f, 0xb8, 0xaa, 0x4b, 0x1e, 0x5e, 0x4a
  ]
  timestamp := 0x495fab29
  nBits := 0x1d00ffff
  nonce := 0x7c2bac1d

theorem genesis_header_serializes_to_80_bytes :
    (serialize genesisHeader).length = 80 := by
  apply serialize_length_80
  · norm_num [genesisHeader]
  · norm_num [genesisHeader]
  · norm_num [genesisHeader]
  · norm_num [genesisHeader]
  · simp [genesisHeader]
  · simp [genesisHeader]

/-- FIPS SHA256d known-answer check against Bitcoin mainnet genesis. -/
theorem genesis_sha256d_exact :
    displayedBlockHash genesisHeader = ByteArray.mk #[
      0x00, 0x00, 0x00, 0x00, 0x00, 0x19, 0xd6, 0x68,
      0x9c, 0x08, 0x5a, 0xe1, 0x65, 0x83, 0x1e, 0x93,
      0x4f, 0xf7, 0x63, 0xae, 0x46, 0xa2, 0xa6, 0xc1,
      0x72, 0xb3, 0xf1, 0xb6, 0x0a, 0x8c, 0xe2, 0x6f
    ] := by
  native_decide


/-! ## Compact target decoding and independent proof-of-work check

Bitcoin's compact nBits field stores a signed 23-bit mantissa and an
8-bit exponent. The magnitude is shifted by powers of 256. The sign
and overflow conditions are kept explicit so the comparison is not
silently performed on malformed compact encodings.
-/

/-- Exponent byte of Bitcoin's compact target encoding. -/
def compactExponent (bits : Nat) : Nat :=
  bits / 2^24

/-- Unsigned 23-bit mantissa of Bitcoin's compact target encoding. -/
def compactMantissa (bits : Nat) : Nat :=
  bits % 2^23

/-- Whether the compact target sign bit is set. -/
def compactNegative (bits : Nat) : Bool :=
  decide ((bits / 2^23) % 2 = 1)

/-- Bitcoin Core's compact-target overflow conditions. -/
def compactOverflow (bits : Nat) : Bool :=
  let size := compactExponent bits
  let word := compactMantissa bits
  (size > 34) || ((word > 0xff) && (size > 33)) ||
    ((word > 0xffff) && (size > 32))

/-- Decode the unsigned magnitude represented by compact nBits. -/
def compactTarget (bits : Nat) : Nat :=
  let size := compactExponent bits
  let word := compactMantissa bits
  if size ≤ 3 then word / 256^(3 - size)
  else word * 256^(size - 3)

/-- A compact target is positive, non-negative, and does not overflow. -/
def validCompactTarget (bits : Nat) : Prop :=
  bits < 2^32 ∧
  compactMantissa bits > 0 ∧
  compactNegative bits = false ∧
  compactOverflow bits = false

/-- Bitcoin mainnet's proof-of-work limit, expressed as an integer. -/
def mainnetPowLimit : Nat :=
  0xffff * 256^26

/-- Mainnet compact target validation includes the network's powLimit. -/
def validMainnetCompactTarget (bits : Nat) : Prop :=
  validCompactTarget bits ∧ compactTarget bits ≤ mainnetPowLimit

/-- Interpret displayed block-hash bytes as a big-endian integer. -/
def bytesToNatBE (bytes : List UInt8) : Nat :=
  bytes.foldl (fun acc byte => acc * 256 + byte.toNat) 0

/-- Bitcoin's displayed block-hash integer, in consensus comparison order. -/
def displayedHashValue (h : Header) : Nat :=
  bytesToNatBE (displayedBlockHash h).data.toList

/-- Independent mainnet proof-of-work predicate for a serialized header. -/
def validMainnetProofOfWork (h : Header) : Prop :=
  validMainnetCompactTarget h.nBits ∧
    displayedHashValue h < compactTarget h.nBits

/-- Executable independent mainnet PoW check for a supplied 80-byte header model. -/
def checkMainnetProofOfWork (h : Header) : Bool :=
  decide (h.nBits < 2^32) &&
  decide (compactMantissa h.nBits > 0) &&
  !compactNegative h.nBits &&
  !compactOverflow h.nBits &&
  decide (compactTarget h.nBits ≤ mainnetPowLimit) &&
  decide (displayedHashValue h < compactTarget h.nBits)

/-- Soundness: a positive Boolean result implies the consensus predicate. -/
theorem checkMainnetProofOfWork_sound (h : Header)
    (accepted : checkMainnetProofOfWork h = true) :
    validMainnetProofOfWork h := by
  simp [checkMainnetProofOfWork] at accepted
  rcases accepted with ⟨⟨⟨⟨⟨hbits, hmantissa⟩, hnegative⟩, hoverflow⟩, hlimit⟩, hhash⟩
  exact ⟨⟨⟨hbits, ⟨hmantissa, ⟨hnegative, hoverflow⟩⟩⟩,
    hlimit⟩, hhash⟩

/-- Completeness: a header satisfying the predicate is accepted by the checker. -/
theorem checkMainnetProofOfWork_complete (h : Header)
    (valid : validMainnetProofOfWork h) :
    checkMainnetProofOfWork h = true := by
  have hcompact := valid.1.1
  have hlimit := valid.1.2
  have hhash := valid.2
  have hbits := hcompact.1
  have hmantissa := hcompact.2.1
  have hnegative := hcompact.2.2.1
  have hoverflow := hcompact.2.2.2
  have hbits32 : h.nBits < 4294967296 := by
    norm_num at hbits
    exact hbits
  simp [checkMainnetProofOfWork, hbits32, hmantissa, hnegative,
    hoverflow, hlimit, hhash]

/-- The mainnet genesis nBits decodes to 0xFFFF × 256^26. -/
theorem genesis_compact_target_exact :
    compactTarget genesisHeader.nBits = 0xffff * 256^26 := by
  norm_num [compactTarget, compactExponent, compactMantissa, genesisHeader]

/-- The mainnet genesis compact target has no sign or overflow flags. -/
theorem genesis_compact_target_valid :
    validCompactTarget genesisHeader.nBits := by
  norm_num [validCompactTarget, compactMantissa, compactNegative,
    compactOverflow, compactExponent, genesisHeader]

/-- Independent Bitcoin consensus comparison: genesis hash is below nBits target. -/
theorem genesis_hash_below_compact_target :
    displayedHashValue genesisHeader < compactTarget genesisHeader.nBits := by
  native_decide

/-- Genesis passes the explicit compact-target and hash comparison predicate. -/
theorem genesis_valid_proof_of_work :
    validCompactTarget genesisHeader.nBits ∧
      displayedHashValue genesisHeader < compactTarget genesisHeader.nBits := by
  exact ⟨genesis_compact_target_valid, genesis_hash_below_compact_target⟩

/-- Mainnet genesis is at the mainnet powLimit and passes the generic PoW verifier. -/
theorem genesis_valid_mainnet_proof_of_work :
    validMainnetProofOfWork genesisHeader := by
  constructor
  · constructor
    · exact genesis_compact_target_valid
    · rw [genesis_compact_target_exact]
      rfl
  · exact genesis_hash_below_compact_target


end Ashlynn.M311.Bitcoin
