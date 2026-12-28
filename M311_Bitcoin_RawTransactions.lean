import M311_Bitcoin_Merkle_Bridge

/-!
Raw-transaction to M-311/Bitcoin bridge.

A block's transaction section is CompactSize(transaction-count) followed by
the already-serialized transactions in order. Each transaction ID is SHA256d
of its serialized bytes in internal digest byte order. Those IDs feed the
duplicate-last Merkle reduction from M311_Bitcoin_Merkle_Bridge.

The candidate payload is required to equal this canonical transaction section;
the transaction list is supplied explicitly rather than parsed from opaque bytes.
-/

namespace Ashlynn.M311.Bitcoin

/-- Encode a natural number as a fixed-width little-endian byte sequence. -/
def encodeUIntLE (width value : Nat) : List UInt8 :=
  (List.range width).map (fun i => UInt8.ofNat ((value / 256^i) % 256))

/-- Bitcoin CompactSize integer encoding. -/
def encodeCompactSize (value : Nat) : List UInt8 :=
  if value < 253 then
    [UInt8.ofNat value]
  else if value ≤ 65535 then
    0xfd :: encodeUIntLE 2 value
  else if value ≤ 4294967295 then
    0xfe :: encodeUIntLE 4 value
  else
    0xff :: encodeUIntLE 8 value

/-- Canonical block transaction section: CompactSize count then raw tx bytes. -/
def encodeTransactionBundle (transactions : List ByteArray) : ByteArray :=
  ByteArray.mk
    ((encodeCompactSize transactions.length ++
      transactions.flatMap (fun tx => tx.data.toList)).toArray)

/-- Bitcoin transaction ID in internal digest byte order. -/
def rawTransactionId (rawTransaction : ByteArray) : ByteArray :=
  LeanSha256.hash (LeanSha256.hash rawTransaction)

/-- Compute ordered internal transaction IDs from serialized transactions. -/
def rawTransactionIds (transactions : List ByteArray) : List ByteArray :=
  transactions.map rawTransactionId

/-- Header with the M-311 nonce and Merkle root computed from raw transactions. -/
def headerWithM311RawTransactions
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ByteArray) : Header :=
  headerWithM311Transactions template candidate (rawTransactionIds transactions)

/-- Full validity: payload commitment, transaction IDs, header shape, and PoW. -/
def validM311RawTransactionCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ByteArray) : Prop :=
  candidate.payload.data = (encodeTransactionBundle transactions).data ∧
  validM311TransactionCandidate template candidate (rawTransactionIds transactions)

/-- Executable check that the emitted payload matches the transaction list and PoW. -/
def checkM311RawTransactionCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ByteArray) : Bool :=
  decide (candidate.payload.data = (encodeTransactionBundle transactions).data) &&
  checkM311TransactionCandidate template candidate (rawTransactionIds transactions)

/-- Soundness: accepted raw transaction bundles satisfy payload, Merkle, and PoW checks. -/
theorem checkM311RawTransactionCandidate_sound
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ByteArray)
    (accepted : checkM311RawTransactionCandidate template candidate transactions = true) :
    validM311RawTransactionCandidate template candidate transactions := by
  simp only [checkM311RawTransactionCandidate, Bool.and_eq_true] at accepted
  rcases accepted with ⟨hpayload, hcheck⟩
  exact ⟨of_decide_eq_true hpayload,
    checkM311TransactionCandidate_sound template candidate
      (rawTransactionIds transactions) hcheck⟩

/-- Completeness: a valid raw transaction bundle is accepted by the bridge. -/
theorem checkM311RawTransactionCandidate_complete
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ByteArray)
    (valid : validM311RawTransactionCandidate template candidate transactions) :
    checkM311RawTransactionCandidate template candidate transactions = true := by
  rcases valid with ⟨hpayload, hcheck⟩
  simp [checkM311RawTransactionCandidate, hpayload,
    checkM311TransactionCandidate_complete template candidate
      (rawTransactionIds transactions) hcheck]

/-- Raw transaction IDs are exactly the SHA256d digests of supplied bytes. -/
theorem rawTransactionId_exact (rawTransaction : ByteArray) :
    rawTransactionId rawTransaction =
      LeanSha256.hash (LeanSha256.hash rawTransaction) := by
  rfl

/-- Candidate payload equality is checked against the canonical transaction section. -/
theorem validM311RawTransactionCandidate_payload
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ByteArray)
    (valid : validM311RawTransactionCandidate template candidate transactions) :
    candidate.payload.data = (encodeTransactionBundle transactions).data :=
  valid.1

end Ashlynn.M311.Bitcoin
