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

end Ashlynn.M311.Bitcoin
