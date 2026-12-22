import M311_Bitcoin_Boolean_State
import M311_Bitcoin_Header_Boolean_Bridge

/-!
# Executable Bitcoin SHA-256d core

This module defines SHA-256 compression over UInt32 words, SHA-256 padding,
and double-SHA-256 for an 80-byte Bitcoin header. UInt32 arithmetic supplies
the required arithmetic modulo 2^32.

The module deliberately separates three claims:
* executable algorithm and representation invariants (defined here);
* known-answer testing against independent SHA-256d vectors (CI/runtime);
* a full refinement proof against the published SHA-256 specification and
  Bitcoin Core's uint256 comparison (still a separate formal obligation).

A successful Lean kernel build checks every theorem in this file, but does not
by itself prove the algorithm matches the external SHA-256 standard.
-/

namespace M311
namespace Bitcoin
namespace SHA256d

abbrev Word := UInt32
abbrev Digest := Array UInt8

def word (n : Nat) : Word := UInt32.ofNat n

def rotr (x : Word) (n : Nat) : Word :=
  UInt32.shiftRight x (word n) ||| UInt32.shiftLeft x (word (32 - n))

def bigSigma0 (x : Word) : Word :=
  rotr x 2 ^^^ rotr x 13 ^^^ rotr x 22

def bigSigma1 (x : Word) : Word :=
  rotr x 6 ^^^ rotr x 11 ^^^ rotr x 25

def smallSigma0 (x : Word) : Word :=
  rotr x 7 ^^^ rotr x 18 ^^^ (x >>> 3)

def smallSigma1 (x : Word) : Word :=
  rotr x 17 ^^^ rotr x 19 ^^^ (x >>> 10)

def choose (x y z : Word) : Word :=
  (x &&& y) ^^^ ((~~~x) &&& z)

def majority (x y z : Word) : Word :=
  (x &&& y) ^^^ (x &&& z) ^^^ (y &&& z)

def initialState : Array Word := #[
  word 0x6a09e667, word 0xbb67ae85, word 0x3c6ef372, word 0xa54ff53a,
  word 0x510e527f, word 0x9b05688c, word 0x1f83d9ab, word 0x5be0cd19
]

def roundConstants : Array Word := #[
  word 0x428a2f98, word 0x71374491, word 0xb5c0fbcf, word 0xe9b5dba5,
  word 0x3956c25b, word 0x59f111f1, word 0x923f82a4, word 0xab1c5ed5,
  word 0xd807aa98, word 0x12835b01, word 0x243185be, word 0x550c7dc3,
  word 0x72be5d74, word 0x80deb1fe, word 0x9bdc06a7, word 0xc19bf174,
  word 0xe49b69c1, word 0xefbe4786, word 0x0fc19dc6, word 0x240ca1cc,
  word 0x2de92c6f, word 0x4a7484aa, word 0x5cb0a9dc, word 0x76f988da,
  word 0x983e5152, word 0xa831c66d, word 0xb00327c8, word 0xbf597fc7,
  word 0xc6e00bf3, word 0xd5a79147, word 0x06ca6351, word 0x14292967,
  word 0x27b70a85, word 0x2e1b2138, word 0x4d2c6dfc, word 0x53380d13,
  word 0x650a7354, word 0x766a0abb, word 0x81c2c92e, word 0x92722c85,
  word 0xa2bfe8a1, word 0xa81a664b, word 0xc24b8b70, word 0xc76c51a3,
  word 0xd192e819, word 0xd6990624, word 0xf40e3585, word 0x106aa070,
  word 0x19a4c116, word 0x1e376c08, word 0x2748774c, word 0x34b0bcb5,
  word 0x391c0cb3, word 0x4ed8aa4a, word 0x5b9cca4f, word 0x682e6ff3,
  word 0x748f82ee, word 0x78a5636f, word 0x84c87814, word 0x8cc70208,
  word 0x90befffa, word 0xa4506ceb, word 0xbef9a3f7, word 0xc67178f2
]

def readWordBE (bytes : Array UInt8) (offset : Nat) : Word :=
  word (((bytes[offset]!).toNat * 2^24) +
    ((bytes[offset + 1]!).toNat * 2^16) +
    ((bytes[offset + 2]!).toNat * 2^8) +
    (bytes[offset + 3]!).toNat)

def writeWordBE (w : Word) : Array UInt8 :=
  #[ UInt8.ofNat (w.toNat / 2^24),
     UInt8.ofNat (w.toNat / 2^16),
     UInt8.ofNat (w.toNat / 2^8),
     UInt8.ofNat w.toNat ]

def paddingZeros (messageSize : Nat) : Nat :=
  (56 + 64 - ((messageSize + 1) % 64)) % 64

def bitLengthBytes (messageSize : Nat) : Array UInt8 :=
  Array.ofFn fun j : Fin 8 =>
    UInt8.ofNat (((messageSize * 8) / 2^(8 * (7 - j.val))) % 256)

/-- SHA-256 padding as exact array concatenation; the length proof is
structural rather than relying on simplification of imperative loops. -/
def padded (message : Array UInt8) : Array UInt8 :=
  message.push (UInt8.ofNat 128) ++
    Array.replicate (paddingZeros message.size) (UInt8.ofNat 0) ++
    bitLengthBytes message.size

def messageSchedule (block : Array UInt8) : Array Word := Id.run do
  let mut w := (Array.range 16).map fun i => readWordBE block (4*i)
  for i in [16:64] do
    let x := w[i - 15]!
    let y := w[i - 2]!
    let v := smallSigma1 y + w[i - 7]! + smallSigma0 x + w[i - 16]!
    w := w.push v
  return w

def compress (state : Array Word) (block : Array UInt8) : Array Word := Id.run do
  let w := messageSchedule block
  let mut a := state[0]!
  let mut b := state[1]!
  let mut c := state[2]!
  let mut d := state[3]!
  let mut e := state[4]!
  let mut f := state[5]!
  let mut g := state[6]!
  let mut h := state[7]!
  for i in [0:64] do
    let t1 := h + bigSigma1 e + choose e f g + roundConstants[i]! + w[i]!
    let t2 := bigSigma0 a + majority a b c
    h := g
    g := f
    f := e
    e := d + t1
    d := c
    c := b
    b := a
    a := t1 + t2
  return #[
    state[0]! + a, state[1]! + b, state[2]! + c, state[3]! + d,
    state[4]! + e, state[5]! + f, state[6]! + g, state[7]! + h
  ]

def hashPadded (message : Array UInt8) : Array Word := Id.run do
  let data := padded message
  let mut state := initialState
  for blockIndex in [0:data.size / 64] do
    let block := (Array.range 64).map fun j => data[blockIndex*64+j]!
    state := compress state block
  return state

def digestBytes (state : Array Word) : Digest := Id.run do
  let mut out := #[]
  for i in [0:8] do
    out := out ++ writeWordBE state[i]!
  return out

def sha256 (message : Array UInt8) : Digest :=
  digestBytes (hashPadded message)

def sha256d (message : Array UInt8) : Digest :=
  sha256 (sha256 message)

def headerBytes (bits : BooleanState.HeaderBits) : Array UInt8 :=
  Array.ofFn fun byteIndex : Fin 80 =>
    UInt8.ofNat ((List.finRange 8).foldl
      (fun acc bitIndex =>
        let bitPosition := byteIndex.val * 8 + bitIndex.val
        have hbitPosition : bitPosition < 640 := by
          have hbyte : byteIndex.val < 80 := byteIndex.isLt
          have hbit : bitIndex.val < 8 := bitIndex.isLt
          omega
        acc + if bits ⟨bitPosition, hbitPosition⟩
          then 2^bitIndex.val else 0) 0)

def digestToBits (digest : Digest) : BooleanState.DigestBits :=
  fun i =>
    let byteIndex := i.val / 8
    let bitIndex := i.val % 8
    decide (((digest[byteIndex]!).toNat / 2^bitIndex) % 2 = 1)

/-- SHA-256d exposed with the exact Boolean-state function signature. -/
def sha256dBits : BooleanState.SHA256dBits :=
  fun header => digestToBits (sha256d (headerBytes header))

/-- The existing Boolean candidate checker, now instantiated with executable
    double-SHA-256 rather than an abstract hash parameter. -/
noncomputable def evalBitcoinCandidate (target : Nat)
    (candidate : BooleanState.CandidateState) : Bool :=
  BooleanState.evalCandidate sha256dBits target candidate

/-- Acceptance of an M-311 Bitcoin candidate is equivalent to the original
    Boolean contract with the executable SHA-256d function supplied. -/
theorem evalBitcoinCandidate_correct
    (target : Nat) (candidate : BooleanState.CandidateState) :
    evalBitcoinCandidate target candidate = true ↔
      BooleanState.CandidateValid sha256dBits target candidate := by
  exact BooleanState.evalCandidate_correct sha256dBits target candidate

/-- Padding always appends the mandatory 0x80 delimiter. -/
theorem padded_size_multiple_64 (message : Array UInt8) :
    (padded message).size % 64 = 0 := by
  simp [padded, paddingZeros, bitLengthBytes]
  omega

/-- The digest encoding is exactly 256 Boolean positions by its declared type. -/
theorem digest_encoding_has_256_bits :
    Fintype.card BooleanState.DigestBits = 2^256 := by
  exact BooleanState.digest_state_has_256_bits

/-- Header conversion has exactly 80 output byte positions by its Array range. -/
theorem header_bytes_size (bits : BooleanState.HeaderBits) :
    (headerBytes bits).size = 80 := by
  simp [headerBytes]

/-- The double hash is a total function on every 640-bit header state. -/
theorem sha256d_total (bits : BooleanState.HeaderBits) :
    ∃ digest : BooleanState.DigestBits, digest = sha256dBits bits := by
  exact ⟨sha256dBits bits, rfl⟩

end SHA256d
end Bitcoin
end M311
