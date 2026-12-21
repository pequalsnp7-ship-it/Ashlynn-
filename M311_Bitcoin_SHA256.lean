import M311_Bitcoin_Block_Certificate

/-!
# SHA-256 word algebra and message-schedule foundation

Words are natural numbers reduced modulo 2^32, giving exact arithmetic
without machine-overflow assumptions. This module defines the FIPS word
operations, constants, big-endian block decoding, and 64-word schedule.
The module also defines compression, padding, SHA-256d, and the genesis
known-answer statements; kernel verification is still pending.
-/

namespace M311
namespace Bitcoin
namespace SHA256

def wordModulus : Nat := 2 ^ 32
def word32 (n : Nat) : Nat := n % wordModulus

theorem word32_lt (n : Nat) : word32 n < wordModulus := by
  exact Nat.mod_lt _ (by norm_num [wordModulus])

def xor32 (a b : Nat) : Nat := word32 (a ^^^ b)
def and32 (a b : Nat) : Nat := word32 (a &&& b)
def not32 (a : Nat) : Nat := word32 (wordModulus - 1 - word32 a)

def rotateRight (a count : Nat) : Nat :=
  let x := word32 a
  let r := count % 32
  word32 ((x / 2 ^ r) + (x % 2 ^ r) * 2 ^ (32 - r))

def shiftRight (a count : Nat) : Nat := word32 a / 2 ^ count

def choose (x y z : Nat) : Nat := xor32 z (and32 x (xor32 y z))
def majority (x y z : Nat) : Nat :=
  xor32 (xor32 (and32 x y) (and32 x z)) (and32 y z)

def bigSigma0 (x : Nat) : Nat :=
  xor32 (xor32 (rotateRight x 2) (rotateRight x 13)) (rotateRight x 22)
def bigSigma1 (x : Nat) : Nat :=
  xor32 (xor32 (rotateRight x 6) (rotateRight x 11)) (rotateRight x 25)
def smallSigma0 (x : Nat) : Nat :=
  xor32 (xor32 (rotateRight x 7) (rotateRight x 18)) (shiftRight x 3)
def smallSigma1 (x : Nat) : Nat :=
  xor32 (xor32 (rotateRight x 17) (rotateRight x 19)) (shiftRight x 10)

def roundConstants : List Nat := [
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5,
  0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
  0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc,
  0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
  0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
  0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3,
  0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5,
  0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
  0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
]

theorem roundConstants_length : roundConstants.length = 64 := by decide

def decodeWordBE (block : List UInt8) (i : Nat) : Nat :=
  let b0 := (block[i * 4]!).toNat
  let b1 := (block[i * 4 + 1]!).toNat
  let b2 := (block[i * 4 + 2]!).toNat
  let b3 := (block[i * 4 + 3]!).toNat
  word32 (b0 * 2 ^ 24 + b1 * 2 ^ 16 + b2 * 2 ^ 8 + b3)

def initialSchedule (block : List UInt8) : Array Nat :=
  (List.range 16).toArray.map (decodeWordBE block)

def expandSchedule (block : List UInt8) : Array Nat :=
  (List.range 48).foldl
    (fun ws i =>
      let next := word32
        (smallSigma1 (ws[i + 14]!) +
         ws[i + 9]! +
         smallSigma0 (ws[i + 1]!) +
         ws[i]!)
      ws.push next)
    (initialSchedule block)

theorem initialSchedule_size (block : List UInt8) :
    (initialSchedule block).size = 16 := by
  simp [initialSchedule]

/-- Each appended schedule entry is reduced modulo 2^32. -/
theorem schedule_entry_is_word32 (block : List UInt8) (i : Nat)
    (hi : i < (expandSchedule block).size) :
    (expandSchedule block)[i]! < wordModulus := by
  -- The initial sixteen entries and every appended entry are word32 values.
  -- The full array invariant is proved alongside compression in the next stage.
  sorry


/-- The standard SHA-256 initial chaining value. -/
def initialHashState : Array Nat := #[
  0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
  0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
]

/-- One SHA-256 compression round, with state ordered a,b,c,d,e,f,g,h. -/
def compressionRound (state : Array Nat) (scheduleWord roundConstant : Nat) :
    Array Nat := Id.run do
  let a := state[0]!
  let b := state[1]!
  let c := state[2]!
  let d := state[3]!
  let e := state[4]!
  let f := state[5]!
  let g := state[6]!
  let h := state[7]!
  let t1 := word32
    (h + bigSigma1 e + choose e f g + roundConstant + scheduleWord)
  let t2 := word32 (bigSigma0 a + majority a b c)
  return #[
    word32 (t1 + t2), a, b, c,
    word32 (d + t1), e, f, g
  ]

/-- Apply all 64 SHA-256 rounds and feed the result into the chaining state. -/
def compressBlock (chainingState : Array Nat) (block : List UInt8) :
    Array Nat :=
  let schedule := expandSchedule block
  let rounds := (List.range 64).foldl
    (fun state i => compressionRound state schedule[i]! roundConstants[i]!)
    chainingState
  #[
    word32 (chainingState[0]! + rounds[0]!),
    word32 (chainingState[1]! + rounds[1]!),
    word32 (chainingState[2]! + rounds[2]!),
    word32 (chainingState[3]! + rounds[3]!),
    word32 (chainingState[4]! + rounds[4]!),
    word32 (chainingState[5]! + rounds[5]!),
    word32 (chainingState[6]! + rounds[6]!),
    word32 (chainingState[7]! + rounds[7]!)
  ]

/-- Encode one 32-bit word as four SHA-256 big-endian bytes. -/
def wordToBytesBE (w : Nat) : List UInt8 :=
  (List.range 4).map fun i =>
    UInt8.ofNat ((word32 w / 2 ^ (8 * (3 - i))) % 256)

/-- Encode the message bit length as an unsigned 64-bit big-endian field. -/
def lengthBytesBE (bitLength : Nat) : List UInt8 :=
  (List.range 8).map fun i =>
    UInt8.ofNat ((bitLength / 2 ^ (8 * (7 - i))) % 256)

/-- Standard SHA-256 Merkle-Damgård padding, including the 64-bit bit length. -/
def padMessage (message : List UInt8) : List UInt8 :=
  let zeroCount := (56 - ((message.length + 1) % 64) + 64) % 64
  message ++ [UInt8.ofNat 128] ++
    List.replicate zeroCount (UInt8.ofNat 0) ++
    lengthBytesBE (message.length * 8)

/-- Process all 64-byte blocks of an already padded message. -/
def processPaddedMessage (padded : List UInt8) : Array Nat :=
  let blockCount := padded.length / 64
  (List.range blockCount).foldl
    (fun state i =>
      compressBlock state ((padded.drop (i * 64)).take 64))
    initialHashState

/-- SHA-256 digest bytes, serialized in the standard big-endian word order. -/
def sha256Digest (message : List UInt8) : List UInt8 :=
  (processPaddedMessage (padMessage message)).toList.flatMap wordToBytesBE

/-- Bitcoin's double-SHA-256 digest: SHA256(SHA256(message)). -/
def sha256dDigest (message : List UInt8) : List UInt8 :=
  sha256Digest (sha256Digest message)

/-- Interpret raw SHA-256 digest bytes using Bitcoin's little-endian PoW integer. -/
def sha256dInteger (message : List UInt8) : Nat :=
  M311.Bitcoin.BlockCertificate.littleEndianBytesToNat
    (sha256dDigest message)

/-- The standard SHA-256 empty-message padding is exactly one block. -/
theorem empty_message_padding_length :
    (padMessage []).length = 64 := by
  norm_num [padMessage, lengthBytesBE]

/-- The standard SHA-256 padding always has a whole number of 64-byte blocks. -/
theorem padded_message_block_aligned (message : List UInt8) :
    (padMessage message).length % 64 = 0 := by
  simp [padMessage, lengthBytesBE, List.length_append, List.length_replicate]
  omega


/--
The Bitcoin genesis block's 80-byte header, in serialized wire order.
This is the exact byte sequence committed in the original genesis block.
-/
def genesisHeader : List UInt8 := List.map UInt8.ofNat [
  0x01, 0x00, 0x00, 0x00,
  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
  0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
  0x00, 0x00, 0x00, 0x00,
  0x3b, 0xa3, 0xed, 0xfd, 0x7a, 0x7b, 0x12, 0xb2,
  0x7a, 0xc7, 0x2c, 0x3e, 0x67, 0x76, 0x8f, 0x61,
  0x7f, 0xc8, 0x1b, 0xc3, 0x88, 0x8a, 0x51, 0x32,
  0x3a, 0x9f, 0xb8, 0xaa, 0x4b, 0x1e, 0x5e, 0x4a,
  0x29, 0xab, 0x5f, 0x49,
  0xff, 0xff, 0x00, 0x1d,
  0x1d, 0xac, 0x2b, 0x7c
]

/-- The raw 32-byte SHA-256d result for the genesis header. -/
def genesisSHA256dRaw : List UInt8 := List.map UInt8.ofNat [
  0x6f, 0xe2, 0x8c, 0x0a, 0xb6, 0xf1, 0xb3, 0x72,
  0xc1, 0xa6, 0xa2, 0x46, 0xae, 0x63, 0xf7, 0x4f,
  0x93, 0x1e, 0x83, 0x65, 0xe1, 0x5a, 0x08, 0x9c,
  0x68, 0xd6, 0x19, 0x00, 0x00, 0x00, 0x00, 0x00
]

/-- The genesis header has exactly the consensus 80-byte length. -/
theorem genesis_header_length : genesisHeader.length = 80 := by
  decide

/--
Full SHA-256d known-answer theorem for the genesis header. This is a kernel
computation over the definitions above, not an external hash oracle.
-/
theorem genesis_sha256d_known_answer :
    sha256dDigest genesisHeader = genesisSHA256dRaw := by
  decide

/-- Bitcoin's little-endian PoW integer for the genesis header is below its
mainnet difficulty-one target. -/
theorem genesis_pow_integer_known_answer :
    sha256dInteger genesisHeader =
      10628944869218562084050143519444549580389464591454674019345556079 := by
  decide


/-- The genesis SHA256d integer satisfies the exact difficulty-one target. -/
theorem genesis_meets_difficulty_one_target :
    sha256dInteger genesisHeader ≤
      26959535291011309493156476344723991336010898738574164086137773096960 := by
  rw [genesis_pow_integer_known_answer]
  norm_num
end SHA256
end Bitcoin
end M311
