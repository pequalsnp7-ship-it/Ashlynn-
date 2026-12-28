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

/-- CompactSize encodes values below the marker directly in one byte. -/
theorem compactSize_one :
    encodeCompactSize 1 = [UInt8.ofNat 1] := by
  norm_num [encodeCompactSize]

/-- CompactSize uses the 0xFD marker and two little-endian bytes at 253. -/
theorem compactSize_253 :
    encodeCompactSize 253 = [0xfd, 0xfd, 0x00] := by
  native_decide

/-- CompactSize uses the 0xFD form through 65535. -/
theorem compactSize_65535 :
    encodeCompactSize 65535 = [0xfd, 0xff, 0xff] := by
  native_decide

/-- CompactSize switches to the 0xFE marker above the 16-bit range. -/
theorem compactSize_65536 :
    encodeCompactSize 65536 = [0xfe, 0x00, 0x00, 0x01, 0x00] := by
  native_decide

/-- CompactSize uses the 0xFF marker above the 32-bit range. -/
theorem compactSize_4294967296 :
    encodeCompactSize 4294967296 =
      [0xff, 0x00, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00] := by
  native_decide

/-- Double-SHA256 of the supplied serialization in internal digest byte order.

For a legacy transaction, the wire bytes are also its txid preimage. For a
SegWit transaction, callers must supply the witness-stripped serialization
for txid; hashing the full wire bytes yields the wtxid instead. The structural
stream parser computes that stripped preimage before calling this function.
-/
def rawTransactionId (rawTransaction : ByteArray) : ByteArray :=
  LeanSha256.hash (LeanSha256.hash rawTransaction)

/-- Hash an ordered list of supplied transaction serializations/preimages.

For SegWit wire transactions, use the parsed witness-stripped preimages rather
than passing the full wire encodings directly.
-/
def rawTransactionIds (transactions : List ByteArray) : List ByteArray :=
  transactions.map rawTransactionId

/-- Detect the BIP144 marker/flag in a serialized transaction. -/
def isSegWitWireTransaction (rawTransaction : ByteArray) : Bool :=
  match rawTransaction.data.toList.drop 4 with
  | marker :: flag :: _ => marker.toNat = 0 && flag.toNat = 1
  | _ => false

/-- True only when every supplied wire transaction uses legacy serialization. -/
def allLegacyTransactionWireEncodings (transactions : List ByteArray) : Bool :=
  transactions.all (fun transaction => !isSegWitWireTransaction transaction)

/-- The serialized 204-byte coinbase transaction from Bitcoin mainnet genesis. -/
def genesisCoinbaseRawTransaction : ByteArray :=
  ByteArray.mk #[
    0x01, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0xff, 0xff, 0xff,
    0xff, 0x4d, 0x04, 0xff, 0xff, 0x00, 0x1d, 0x01,
    0x04, 0x45, 0x54, 0x68, 0x65, 0x20, 0x54, 0x69,
    0x6d, 0x65, 0x73, 0x20, 0x30, 0x33, 0x2f, 0x4a,
    0x61, 0x6e, 0x2f, 0x32, 0x30, 0x30, 0x39, 0x20,
    0x43, 0x68, 0x61, 0x6e, 0x63, 0x65, 0x6c, 0x6c,
    0x6f, 0x72, 0x20, 0x6f, 0x6e, 0x20, 0x62, 0x72,
    0x69, 0x6e, 0x6b, 0x20, 0x6f, 0x66, 0x20, 0x73,
    0x65, 0x63, 0x6f, 0x6e, 0x64, 0x20, 0x62, 0x61,
    0x69, 0x6c, 0x6f, 0x75, 0x74, 0x20, 0x66, 0x6f,
    0x72, 0x20, 0x62, 0x61, 0x6e, 0x6b, 0x73, 0xff,
    0xff, 0xff, 0xff, 0x01, 0x00, 0xf2, 0x05, 0x2a,
    0x01, 0x00, 0x00, 0x00, 0x43, 0x41, 0x04, 0x67,
    0x8a, 0xfd, 0xb0, 0xfe, 0x55, 0x48, 0x27, 0x19,
    0x67, 0xf1, 0xa6, 0x71, 0x30, 0xb7, 0x10, 0x5c,
    0xd6, 0xa8, 0x28, 0xe0, 0x39, 0x09, 0xa6, 0x79,
    0x62, 0xe0, 0xea, 0x1f, 0x61, 0xde, 0xb6, 0x49,
    0xf6, 0xbc, 0x3f, 0x4c, 0xef, 0x38, 0xc4, 0xf3,
    0x55, 0x04, 0xe5, 0x1e, 0xc1, 0x12, 0xde, 0x5c,
    0x38, 0x4d, 0xf7, 0xba, 0x0b, 0x8d, 0x57, 0x8a,
    0x4c, 0x70, 0x2b, 0x6b, 0xf1, 0x1d, 0x5f, 0xac,
    0x00, 0x00, 0x00, 0x00
  ]

/-- The known genesis coinbase transaction is exactly 204 bytes. -/
theorem genesis_coinbase_raw_length :
    genesisCoinbaseRawTransaction.size = 204 := by
  native_decide

/-- Genesis coinbase SHA256d in internal byte order equals the header Merkle root. -/
theorem genesis_coinbase_raw_txid :
    rawTransactionId genesisCoinbaseRawTransaction = ByteArray.mk #[
      0x3b, 0xa3, 0xed, 0xfd, 0x7a, 0x7b, 0x12, 0xb2,
      0x7a, 0xc7, 0x2c, 0x3e, 0x67, 0x76, 0x8f, 0x61,
      0x7f, 0xc8, 0x1b, 0xc3, 0x88, 0x8a, 0x51, 0x32,
      0x3a, 0x9f, 0xb8, 0xaa, 0x4b, 0x1e, 0x5e, 0x4a
    ] := by
  native_decide

/-- A one-transaction block has that transaction's internal txid as Merkle root. -/
theorem genesis_coinbase_merkle_root :
    bitcoinMerkleRoot (rawTransactionIds [genesisCoinbaseRawTransaction]) =
      ByteArray.mk #[
        0x3b, 0xa3, 0xed, 0xfd, 0x7a, 0x7b, 0x12, 0xb2,
        0x7a, 0xc7, 0x2c, 0x3e, 0x67, 0x76, 0x8f, 0x61,
        0x7f, 0xc8, 0x1b, 0xc3, 0x88, 0x8a, 0x51, 0x32,
        0x3a, 0x9f, 0xb8, 0xaa, 0x4b, 0x1e, 0x5e, 0x4a
      ] := by
  simpa [bitcoinMerkleRoot, rawTransactionIds, merkleRootFuel] using
    genesis_coinbase_raw_txid


/-- Header with the M-311 nonce and Merkle root computed from raw transactions. -/
def headerWithM311RawTransactions
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ByteArray) : Header :=
  headerWithM311Transactions template candidate (rawTransactionIds transactions)

/-- Legacy-only validity: payload commitment, legacy txids, header shape, and PoW.

SegWit wire transactions must use the structural stream parser, which strips
witness data before calculating txids. This helper rejects SegWit encodings.
-/
def validM311RawTransactionCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ByteArray) : Prop :=
  allLegacyTransactionWireEncodings transactions = true ∧
  candidate.payload.data = (encodeTransactionBundle transactions).data ∧
  validM311TransactionCandidate template candidate (rawTransactionIds transactions)

/-- Executable legacy-only raw transaction check; SegWit is handled by the stream parser. -/
def checkM311RawTransactionCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ByteArray) : Bool :=
  decide (allLegacyTransactionWireEncodings transactions = true) &&
    (decide (candidate.payload.data = (encodeTransactionBundle transactions).data) &&
      checkM311TransactionCandidate template candidate (rawTransactionIds transactions))

/-- Soundness: accepted legacy bundles satisfy encoding, payload, Merkle, and PoW checks. -/
theorem checkM311RawTransactionCandidate_sound
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ByteArray)
    (accepted : checkM311RawTransactionCandidate template candidate transactions = true) :
    validM311RawTransactionCandidate template candidate transactions := by
  simp only [checkM311RawTransactionCandidate, Bool.and_eq_true] at accepted
  rcases accepted with ⟨hlegacy, hpayload, hcheck⟩
  exact ⟨of_decide_eq_true hlegacy, of_decide_eq_true hpayload,
    checkM311TransactionCandidate_sound template candidate
      (rawTransactionIds transactions) hcheck⟩

/-- Completeness: a valid legacy raw transaction bundle is accepted by the bridge. -/
theorem checkM311RawTransactionCandidate_complete
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ByteArray)
    (valid : validM311RawTransactionCandidate template candidate transactions) :
    checkM311RawTransactionCandidate template candidate transactions = true := by
  rcases valid with ⟨hlegacy, hpayload, hcheck⟩
  simp [checkM311RawTransactionCandidate, hlegacy, hpayload,
    checkM311TransactionCandidate_complete template candidate
      (rawTransactionIds transactions) hcheck]

/-- V7 telemetry fixture carrying the mainnet genesis nonce. -/
def genesisCoinbaseTelemetry : Telemetry.V7.Channel37.RotorTelemetry where
  nonce := UInt32.ofNat 0x7c2bac1d
  ihoX := 0
  ihoY := 0
  sebScale := 0
  channel37 := UInt32.ofNat 37

theorem genesis_coinbase_nonce_exact :
    (UInt32.ofNat 0x7c2bac1d).toNat = 0x7c2bac1d := by
  native_decide

/-- M-311 candidate fixture carrying the canonical genesis coinbase bundle. -/
def genesisCoinbaseCandidate : Telemetry.V7.Verification.Candidate :=
  Telemetry.V7.Verification.emitCandidateWithPayload
    genesisCoinbaseTelemetry
    (encodeTransactionBundle [genesisCoinbaseRawTransaction])

/-- Fieldwise extensionality for the Bitcoin header record. -/
theorem header_ext {a b : Header}
    (hv : a.version = b.version)
    (hp : a.previousBlockHashWire = b.previousBlockHashWire)
    (hm : a.merkleRootWire = b.merkleRootWire)
    (ht : a.timestamp = b.timestamp)
    (hb : a.nBits = b.nBits)
    (hn : a.nonce = b.nonce) : a = b := by
  cases a
  cases b
  simp_all

/-- The transaction-derived candidate header reproduces the mainnet genesis header. -/
theorem genesis_coinbase_candidate_header_exact :
    headerWithM311RawTransactions genesisHeader genesisCoinbaseCandidate
      [genesisCoinbaseRawTransaction] = genesisHeader := by
  apply header_ext <;>
    simp [headerWithM311RawTransactions, headerWithM311Transactions,
      genesisCoinbaseCandidate, genesisCoinbaseTelemetry,
      Telemetry.V7.Verification.emitCandidateWithPayload,
      genesis_coinbase_merkle_root, genesis_coinbase_nonce_exact, genesisHeader]

/-- The genesis raw-transaction candidate passes the complete M-311/Bitcoin bridge. -/
theorem genesis_coinbase_raw_candidate_valid :
    validM311RawTransactionCandidate genesisHeader genesisCoinbaseCandidate
      [genesisCoinbaseRawTransaction] := by
  constructor
  · native_decide
  · constructor
    · rfl
    · change
        validTransactionIds (rawTransactionIds [genesisCoinbaseRawTransaction]) ∧
        validHeaderShape (headerWithM311RawTransactions genesisHeader
          genesisCoinbaseCandidate [genesisCoinbaseRawTransaction]) ∧
        validMainnetProofOfWork (headerWithM311RawTransactions genesisHeader
          genesisCoinbaseCandidate [genesisCoinbaseRawTransaction])
      rw [genesis_coinbase_candidate_header_exact]
      constructor
      · have hrootSize :
            (bitcoinMerkleRoot (rawTransactionIds [genesisCoinbaseRawTransaction])).size = 32 := by
          rw [genesis_coinbase_merkle_root, ← genesis_coinbase_raw_txid]
          exact sha256d_digest_size genesisCoinbaseRawTransaction
        have hids :
            allTransactionIdsAre32Bytes
              (rawTransactionIds [genesisCoinbaseRawTransaction]) = true := by
          native_decide
        have hnonempty :
            (!(rawTransactionIds [genesisCoinbaseRawTransaction]).isEmpty) = true := by
          simp [rawTransactionIds]
        change validTransactionIdsCheck
          (rawTransactionIds [genesisCoinbaseRawTransaction]) = true
        simp [validTransactionIdsCheck, hids, hnonempty, hrootSize]
      · constructor
        · norm_num [validHeaderShape, validHeaderShapeCheck, genesisHeader]
        · exact genesis_valid_mainnet_proof_of_work

/-- Executable end-to-end known-answer: genesis payload, txid, Merkle root, and PoW pass. -/
theorem genesis_coinbase_raw_candidate_accepted :
    checkM311RawTransactionCandidate genesisHeader genesisCoinbaseCandidate
      [genesisCoinbaseRawTransaction] = true := by
  exact checkM311RawTransactionCandidate_complete _ _ _
    genesis_coinbase_raw_candidate_valid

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
  valid.2.1

#print axioms compactSize_one
#print axioms compactSize_253
#print axioms compactSize_65535
#print axioms compactSize_65536
#print axioms compactSize_4294967296
#print axioms genesis_coinbase_raw_length
#print axioms genesis_coinbase_raw_txid
#print axioms genesis_coinbase_merkle_root
#print axioms genesis_coinbase_candidate_header_exact
#print axioms genesis_coinbase_raw_candidate_valid
#print axioms genesis_coinbase_raw_candidate_accepted

end Ashlynn.M311.Bitcoin
