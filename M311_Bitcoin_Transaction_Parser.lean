import M311_Bitcoin_RawTransactions

/-!
Canonical Bitcoin transaction-section parser and M-311 output adapter.

Bitcoin's block transaction section has a CompactSize transaction count,
then concatenated transaction encodings. It does not prefix each transaction
with its byte length. Therefore this parser takes a boundary manifest
(transaction byte lengths) from the transaction producer and verifies every
boundary, the canonical count, complete consumption, and exact transaction
bytes. It does not guess boundaries in opaque bytes.

The resulting transaction list is passed to the existing SHA256d, Merkle,
header, and independent proof-of-work checker. The adapter only packages
already-produced M-311 telemetry and transaction bytes; it does not alter
the Boolean SAT state or perform candidate search.
-/

namespace Ashlynn.M311.Bitcoin

/-- Interpret little-endian bytes as a natural number. -/
def compactSizeLE (bytes : List UInt8) : Nat :=
  (bytes.reverse).foldl (fun acc byte => acc * 256 + byte.toNat) 0

/-- Decode a canonical Bitcoin CompactSize prefix and return its tail. -/
def decodeCompactSize : List UInt8 → Option (Nat × List UInt8)
  | [] => none
  | marker :: rest =>
      if marker.toNat < 253 then
        some (marker.toNat, rest)
      else if marker.toNat = 253 then
        match rest with
        | a :: b :: tail =>
            let value := compactSizeLE [a, b]
            if value < 253 then none else some (value, tail)
        | _ => none
      else if marker.toNat = 254 then
        match rest with
        | a :: b :: c :: d :: tail =>
            let value := compactSizeLE [a, b, c, d]
            if value ≤ 65535 then none else some (value, tail)
        | _ => none
      else
        match rest with
        | a :: b :: c :: d :: e :: f :: g :: h :: tail =>
            let value := compactSizeLE [a, b, c, d, e, f, g, h]
            if value ≤ 4294967295 then none else some (value, tail)
        | _ => none

/-- Split bytes using producer-supplied transaction lengths; reject truncation. -/
def splitTransactionBytes : List Nat → List UInt8 → Option (List ByteArray)
  | [], remaining =>
      if remaining.isEmpty then some [] else none
  | length :: lengths, remaining =>
      if remaining.length < length then
        none
      else
        match splitTransactionBytes lengths (remaining.drop length) with
        | none => none
        | some transactions =>
            some (ByteArray.mk (remaining.take length).toArray :: transactions)

/-- Parse a block transaction section against its explicit boundary manifest. -/
def parseTransactionBundle
    (payload : ByteArray) (transactionLengths : List Nat) :
    Option (List ByteArray) :=
  match decodeCompactSize payload.data.toList with
  | none => none
  | some (count, body) =>
      if count ≠ transactionLengths.length then
        none
      else
        splitTransactionBytes transactionLengths body

/-- The production adapter packages actual rotor telemetry and serialized txs. -/
def emitM311RawTransactionCandidate
    (telemetry : Telemetry.V7.Channel37.RotorTelemetry)
    (transactions : List ByteArray) :
    Telemetry.V7.Verification.Candidate :=
  Telemetry.V7.Verification.emitCandidateWithPayload
    telemetry (encodeTransactionBundle transactions)

/-- Parsed payload and independent consensus validity for a supplied boundary manifest. -/
def validParsedM311RawTransactionCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactionLengths : List Nat) : Prop :=
  ∃ transactions,
    parseTransactionBundle candidate.payload transactionLengths = some transactions ∧
    validM311RawTransactionCandidate template candidate transactions

/-- Executable parser-plus-independent-verifier gate. -/
def checkParsedM311RawTransactionCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactionLengths : List Nat) : Bool :=
  match parseTransactionBundle candidate.payload transactionLengths with
  | none => false
  | some transactions =>
      checkM311RawTransactionCandidate template candidate transactions

/-- Soundness: accepted parsed output has valid payload, Merkle root, and PoW. -/
theorem checkParsedM311RawTransactionCandidate_sound
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactionLengths : List Nat)
    (accepted : checkParsedM311RawTransactionCandidate
      template candidate transactionLengths = true) :
    validParsedM311RawTransactionCandidate template candidate transactionLengths := by
  unfold checkParsedM311RawTransactionCandidate at accepted
  cases hparse : parseTransactionBundle candidate.payload transactionLengths with
  | none =>
      simp [hparse] at accepted
  | some transactions =>
      simp [hparse] at accepted
      exact ⟨transactions, hparse,
        checkM311RawTransactionCandidate_sound
          template candidate transactions accepted⟩

/-- Completeness: parsed, independently valid output is accepted. -/
theorem checkParsedM311RawTransactionCandidate_complete
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactionLengths : List Nat)
    (valid : validParsedM311RawTransactionCandidate
      template candidate transactionLengths) :
    checkParsedM311RawTransactionCandidate
      template candidate transactionLengths = true := by
  rcases valid with ⟨transactions, hparse, hvalid⟩
  simp [checkParsedM311RawTransactionCandidate, hparse,
    checkM311RawTransactionCandidate_complete
      template candidate transactions hvalid]

/-- Production emission preserves the rotor nonce exactly. -/
theorem emitM311RawTransactionCandidate_nonce
    (telemetry : Telemetry.V7.Channel37.RotorTelemetry)
    (transactions : List ByteArray) :
    (emitM311RawTransactionCandidate telemetry transactions).nonce =
      telemetry.nonce := by
  rfl

/-- Production emission carries the canonical transaction section byte-for-byte. -/
theorem emitM311RawTransactionCandidate_payload
    (telemetry : Telemetry.V7.Channel37.RotorTelemetry)
    (transactions : List ByteArray) :
    (emitM311RawTransactionCandidate telemetry transactions).payload =
      encodeTransactionBundle transactions := by
  rfl

/-- The parser rejects an empty/truncated CompactSize prefix. -/
theorem compactSize_parser_rejects_empty :
    decodeCompactSize [] = none := by
  rfl

/-- Canonical one-byte CompactSize decoding. -/
theorem compactSize_parser_one :
    decodeCompactSize [UInt8.ofNat 1, 0xaa] =
      some (1, [UInt8.ofNat 0xaa]) := by
  rfl

end Ashlynn.M311.Bitcoin
