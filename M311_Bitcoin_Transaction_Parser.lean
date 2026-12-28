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

/-! ## Structural transaction parser

The functions below derive transaction boundaries from the serialized
transaction grammar. They do not accept a side-channel length manifest.
Scripts and witness items are length-delimited by canonical CompactSize;
input/output counts are bounded by the remaining byte budget (fuel).
-/

/-- Consume exactly n bytes, returning the consumed prefix and remaining tail. -/
def consumeTxBytes (n : Nat) (bytes : List UInt8) :
    Option (List UInt8 × List UInt8) :=
  if bytes.length < n then none
  else some (bytes.take n, bytes.drop n)

/-- Parse the script-length and script bytes belonging to one input/output. -/
def consumeTxScript (bytes : List UInt8) : Option (List UInt8) :=
  match decodeCompactSize bytes with
  | none => none
  | some (scriptLength, rest) =>
      match consumeTxBytes scriptLength rest with
      | none => none
      | some (_, tail) => some tail

/-- Parse count legacy input records: outpoint, scriptSig, sequence. -/
def parseTxInputs : Nat → Nat → List UInt8 → Option (List UInt8)
  | 0, 0, rest => some rest
  | 0, _ + 1, _ => none
  | fuel + 1, 0, rest => some rest
  | fuel + 1, count + 1, rest =>
      match consumeTxBytes 36 rest with
      | none => none
      | some (_, afterOutpoint) =>
          match consumeTxScript afterOutpoint with
          | none => none
          | some afterScript =>
              match consumeTxBytes 4 afterScript with
              | none => none
              | some (_, tail) => parseTxInputs fuel count tail
termination_by fuel _ _ => fuel

/-- Parse count output records: 8-byte value followed by a length-prefixed script. -/
def parseTxOutputs : Nat → Nat → List UInt8 → Option (List UInt8)
  | 0, 0, rest => some rest
  | 0, _ + 1, _ => none
  | fuel + 1, 0, rest => some rest
  | fuel + 1, count + 1, rest =>
      match consumeTxBytes 8 rest with
      | none => none
      | some (_, afterValue) =>
          match consumeTxScript afterValue with
          | none => none
          | some tail => parseTxOutputs fuel count tail
termination_by fuel _ _ => fuel

/-- Parse a witness stack's length-prefixed items. -/
def parseTxWitnessItems : Nat → Nat → List UInt8 → Option (List UInt8)
  | 0, 0, rest => some rest
  | 0, _ + 1, _ => none
  | fuel + 1, 0, rest => some rest
  | fuel + 1, count + 1, rest =>
      match decodeCompactSize rest with
      | none => none
      | some (itemLength, afterLength) =>
          match consumeTxBytes itemLength afterLength with
          | none => none
          | some (_, tail) => parseTxWitnessItems fuel count tail
termination_by fuel _ _ => fuel

/-- Parse all input witness stacks and record whether any input has witness data. -/
def parseTxWitnessInputs :
    Nat → Nat → List UInt8 → Option (List UInt8 × Bool)
  | 0, 0, rest => some (rest, false)
  | 0, _ + 1, _ => none
  | fuel + 1, 0, rest => some (rest, false)
  | fuel + 1, count + 1, rest =>
      match decodeCompactSize rest with
      | none => none
      | some (itemCount, afterCount) =>
          match parseTxWitnessItems fuel itemCount afterCount with
          | none => none
          | some tail =>
              match parseTxWitnessInputs fuel count tail with
              | none => none
              | some (finalTail, laterHasWitness) =>
                  some (finalTail, (itemCount > 0) || laterHasWitness)
termination_by fuel _ _ => fuel

/-- Read the input count, distinguishing the SegWit marker/flag from legacy form. -/
def parseTxInputCount (bytes : List UInt8) :
    Option (Bool × Nat × List UInt8) :=
  match bytes with
  | marker :: flag :: tail =>
      if marker.toNat = 0 then
        if flag.toNat = 1 then
          match decodeCompactSize tail with
          | none => none
          | some (count, rest) => some (true, count, rest)
        else none
      else
        match decodeCompactSize bytes with
        | none => none
        | some (count, rest) => some (false, count, rest)
  | _ =>
      match decodeCompactSize bytes with
      | none => none
      | some (count, rest) => some (false, count, rest)

/-- A structurally parsed transaction with distinct txid and wire serializations. -/
structure ParsedBitcoinTransaction where
  raw : ByteArray
  txidPreimage : ByteArray
  deriving DecidableEq

/-- Parse one transaction, retaining the witness-stripped txid preimage. -/
def parseOneBitcoinTransactionDetails
    (bytes : List UInt8) : Option (ParsedBitcoinTransaction × List UInt8) :=
  match consumeTxBytes 4 bytes with
  | none => none
  | some (_, afterVersion) =>
      match parseTxInputCount afterVersion with
      | none => none
      | some (hasWitnessEncoding, inputCount, afterInputCount) =>
          if inputCount = 0 then none else
          match parseTxInputs bytes.length inputCount afterInputCount with
          | none => none
          | some afterInputs =>
              match decodeCompactSize afterInputs with
              | none => none
              | some (outputCount, afterOutputCount) =>
                  if outputCount = 0 then none else
                  match parseTxOutputs bytes.length outputCount afterOutputCount with
                  | none => none
                  | some afterOutputs =>
                      let afterWitness :=
                        if hasWitnessEncoding then
                          match parseTxWitnessInputs bytes.length inputCount afterOutputs with
                          | none => none
                          | some (tail, hasWitness) =>
                              if hasWitness then some tail else none
                        else some afterOutputs
                      match afterWitness with
                      | none => none
                      | some beforeLockTime =>
                          match consumeTxBytes 4 beforeLockTime with
                          | none => none
                          | some (lockTimeBytes, tail) =>
                              let consumed := bytes.length - tail.length
                              let rawBytes := bytes.take consumed
                              let inputCountSource :=
                                if hasWitnessEncoding then afterVersion.drop 2 else afterVersion
                              let inputCountBytes :=
                                inputCountSource.take
                                  (inputCountSource.length - afterInputCount.length)
                              let inputBytes :=
                                afterInputCount.take
                                  (afterInputCount.length - afterInputs.length)
                              let outputCountBytes :=
                                afterInputs.take
                                  (afterInputs.length - afterOutputCount.length)
                              let outputBytes :=
                                afterOutputCount.take
                                  (afterOutputCount.length - afterOutputs.length)
                              let txidBytes :=
                                bytes.take 4 ++ inputCountBytes ++ inputBytes ++
                                  outputCountBytes ++ outputBytes ++ lockTimeBytes
                              some ({ raw := ByteArray.mk rawBytes.toArray
                                      txidPreimage := ByteArray.mk txidBytes.toArray }, tail)

/-- Compatibility view returning the exact wire serialization and remaining stream. -/
def parseOneBitcoinTransaction
    (bytes : List UInt8) : Option (ByteArray × List UInt8) :=
  match parseOneBitcoinTransactionDetails bytes with
  | none => none
  | some (parsed, tail) => some (parsed.raw, tail)

/-- Parse exactly count transactions; fuel prevents attacker-controlled count recursion. -/
def parseBitcoinTransactions :
    Nat → Nat → List UInt8 → Option (List ByteArray × List UInt8)
  | 0, 0, rest => some ([], rest)
  | 0, _ + 1, _ => none
  | fuel + 1, 0, rest => some ([], rest)
  | fuel + 1, count + 1, rest =>
      match parseOneBitcoinTransaction rest with
      | none => none
      | some (transaction, tail) =>
          match parseBitcoinTransactions fuel count tail with
          | none => none
          | some (transactions, finalTail) =>
              some (transaction :: transactions, finalTail)
termination_by fuel _ _ => fuel

/-- Parse a full Bitcoin block transaction section without supplied boundaries. -/
def parseTransactionBundleFromStream (payload : ByteArray) :
    Option (List ByteArray) :=
  match decodeCompactSize payload.data.toList with
  | none => none
  | some (count, body) =>
      if count = 0 then none
      else
        match parseBitcoinTransactions body.length count body with
        | none => none
        | some (transactions, trailing) =>
            if trailing.isEmpty then some transactions else none

/-- Parse count transactions while retaining witness-stripped txid preimages. -/
def parseBitcoinTransactionsDetails :
    Nat → Nat → List UInt8 → Option (List ParsedBitcoinTransaction × List UInt8)
  | 0, 0, rest => some ([], rest)
  | 0, _ + 1, _ => none
  | fuel + 1, 0, rest => some ([], rest)
  | fuel + 1, count + 1, rest =>
      match parseOneBitcoinTransactionDetails rest with
      | none => none
      | some (transaction, tail) =>
          match parseBitcoinTransactionsDetails fuel count tail with
          | none => none
          | some (transactions, finalTail) =>
              some (transaction :: transactions, finalTail)
termination_by fuel _ _ => fuel

/-- Parse a complete transaction section and retain each txid preimage. -/
def parseTransactionBundleDetails (payload : ByteArray) :
    Option (List ParsedBitcoinTransaction) :=
  match decodeCompactSize payload.data.toList with
  | none => none
  | some (count, body) =>
      if count = 0 then none
      else
        match parseBitcoinTransactionsDetails body.length count body with
        | none => none
        | some (transactions, trailing) =>
            if trailing.isEmpty then some transactions else none

/-- Compute txids from stripped serialization, not SegWit witness serialization. -/
def parsedTransactionIds (transactions : List ParsedBitcoinTransaction) :
    List ByteArray :=
  transactions.map (fun transaction => rawTransactionId transaction.txidPreimage)

/-- Candidate payload commitment plus consensus validity using correct txid preimages. -/
def validM311ParsedTransactionCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ParsedBitcoinTransaction) : Prop :=
  candidate.payload.data =
      (encodeTransactionBundle (transactions.map (fun transaction => transaction.raw))).data ∧
  validM311TransactionCandidate template candidate (parsedTransactionIds transactions)

/-- Executable parsed-transaction gate with correct SegWit txid semantics. -/
def checkM311ParsedTransactionCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ParsedBitcoinTransaction) : Bool :=
  decide (candidate.payload.data =
      (encodeTransactionBundle (transactions.map (fun transaction => transaction.raw))).data) &&
  checkM311TransactionCandidate template candidate (parsedTransactionIds transactions)

/-- Soundness of the parsed txid, payload, Merkle-root, and proof-of-work gate. -/
theorem checkM311ParsedTransactionCandidate_sound
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ParsedBitcoinTransaction)
    (accepted : checkM311ParsedTransactionCandidate template candidate transactions = true) :
    validM311ParsedTransactionCandidate template candidate transactions := by
  simp only [checkM311ParsedTransactionCandidate, Bool.and_eq_true] at accepted
  rcases accepted with ⟨hpayload, hconsensus⟩
  exact ⟨of_decide_eq_true hpayload,
    checkM311TransactionCandidate_sound template candidate
      (parsedTransactionIds transactions) hconsensus⟩

/-- Completeness of the parsed txid, payload, Merkle-root, and proof-of-work gate. -/
theorem checkM311ParsedTransactionCandidate_complete
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ParsedBitcoinTransaction)
    (valid : validM311ParsedTransactionCandidate template candidate transactions) :
    checkM311ParsedTransactionCandidate template candidate transactions = true := by
  rcases valid with ⟨hpayload, hconsensus⟩
  simp [checkM311ParsedTransactionCandidate, hpayload,
    checkM311TransactionCandidate_complete template candidate
      (parsedTransactionIds transactions) hconsensus]

/-- Structural parsing followed by the independent consensus verifier. -/
def checkM311TransactionStreamCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate) : Bool :=
  match parseTransactionBundleDetails candidate.payload with
  | none => false
  | some transactions =>
      checkM311ParsedTransactionCandidate template candidate transactions

/-- Soundness: accepted stream has parsed boundaries and correct txid/Merkle/PoW validity. -/
theorem checkM311TransactionStreamCandidate_sound
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (accepted : checkM311TransactionStreamCandidate template candidate = true) :
    ∃ transactions,
      parseTransactionBundleDetails candidate.payload = some transactions ∧
      validM311ParsedTransactionCandidate template candidate transactions := by
  unfold checkM311TransactionStreamCandidate at accepted
  cases hparse : parseTransactionBundleDetails candidate.payload with
  | none => simp [hparse] at accepted
  | some transactions =>
      simp [hparse] at accepted
      exact ⟨transactions, rfl,
        checkM311ParsedTransactionCandidate_sound template candidate transactions accepted⟩

/-- Completeness for a structurally parsed and independently valid stream. -/
theorem checkM311TransactionStreamCandidate_complete
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactions : List ParsedBitcoinTransaction)
    (hparse : parseTransactionBundleDetails candidate.payload = some transactions)
    (hvalid : validM311ParsedTransactionCandidate template candidate transactions) :
    checkM311TransactionStreamCandidate template candidate = true := by
  simp [checkM311TransactionStreamCandidate, hparse,
    checkM311ParsedTransactionCandidate_complete template candidate transactions hvalid]

/-- A minimal framed legacy transaction used to regression-test structural boundaries. -/
def minimalLegacyTransaction : ByteArray :=
  ByteArray.mk (([0x01, 0x00, 0x00, 0x00, 0x01] ++
    List.replicate 36 0 ++ [0x00, 0xff, 0xff, 0xff, 0xff, 0x01] ++
    List.replicate 8 0 ++ [0x00, 0x00, 0x00, 0x00, 0x00]).map UInt8.ofNat).toArray

/-- The minimal legacy transaction is exactly 60 bytes. -/
theorem minimalLegacyTransaction_length :
    minimalLegacyTransaction.size = 60 := by
  native_decide

/-- The structural parser recovers the exact legacy transaction boundary. -/
theorem minimalLegacyTransaction_parses :
    parseOneBitcoinTransaction minimalLegacyTransaction.data.toList =
      some (minimalLegacyTransaction, []) := by
  native_decide

/-- The block transaction-section parser consumes one complete legacy transaction. -/
theorem minimalLegacyBundle_parses :
    parseTransactionBundleFromStream
      (ByteArray.mk (([0x01] ++ minimalLegacyTransaction.data.toList).toArray)) =
      some [minimalLegacyTransaction] := by
  native_decide

/-- Truncated transaction bytes are rejected rather than treated as a shorter tx. -/
theorem truncatedLegacyTransaction_rejected :
    parseOneBitcoinTransaction
      (minimalLegacyTransaction.data.toList.dropLast) = none := by
  native_decide

/-- CompactSize's 0xFD form rejects a noncanonical value below 253. -/
theorem compactSize_parser_rejects_noncanonical_fd :
    decodeCompactSize [0xfd, 0x01, 0x00] = none := by
  native_decide

/-- A canonical 0xFD CompactSize value is decoded little-endian. -/
theorem compactSize_parser_253 :
    decodeCompactSize [0xfd, 0xfd, 0x00] = some (253, []) := by
  native_decide

/-- A canonical 0xFE CompactSize value is decoded little-endian. -/
theorem compactSize_parser_65536 :
    decodeCompactSize [0xfe, 0x00, 0x00, 0x01, 0x00] =
      some (65536, []) := by
  native_decide

/-- A block transaction section rejects unconsumed trailing bytes. -/
theorem transactionBundle_rejects_trailing :
    parseTransactionBundleFromStream
      (ByteArray.mk (([0x01] ++ minimalLegacyTransaction.data.toList ++ [0xaa]).toArray)) =
      none := by
  native_decide

/- Structural parser audit roots. -/
#print axioms checkM311TransactionStreamCandidate_sound
#print axioms checkM311TransactionStreamCandidate_complete
#print axioms minimalLegacyTransaction_parses
#print axioms minimalLegacyBundle_parses
#print axioms truncatedLegacyTransaction_rejected
#print axioms compactSize_parser_rejects_noncanonical_fd
#print axioms compactSize_parser_253
#print axioms compactSize_parser_65536
#print axioms transactionBundle_rejects_trailing

/-! ## SegWit regression and direct telemetry-to-stream emission -/

/-- Minimal structurally valid SegWit transaction with one witness item. -/
def minimalSegwitTransaction : ByteArray :=
  ByteArray.mk (([0x01, 0x00, 0x00, 0x00, 0x00, 0x01, 0x01] ++
    List.replicate 36 0 ++ [0x00, 0xff, 0xff, 0xff, 0xff, 0x01] ++
    List.replicate 8 0 ++ [0x00, 0x01, 0x01, 0xaa, 0x00, 0x00, 0x00, 0x00]
    ).map UInt8.ofNat).toArray

/-- The parser consumes the witness stack and returns the exact SegWit transaction. -/
theorem minimalSegwitTransaction_parses :
    parseOneBitcoinTransaction minimalSegwitTransaction.data.toList =
      some (minimalSegwitTransaction, []) := by
  native_decide

/-- A SegWit transaction section is split without an external boundary manifest. -/
theorem minimalSegwitBundle_parses :
    parseTransactionBundleFromStream
      (ByteArray.mk (([0x01] ++ minimalSegwitTransaction.data.toList).toArray)) =
      some [minimalSegwitTransaction] := by
  native_decide

/-- A marker/flag record with no witness items is rejected as superfluous. -/
def superfluousWitnessTransaction : ByteArray :=
  ByteArray.mk (([0x01, 0x00, 0x00, 0x00, 0x00, 0x01, 0x01] ++
    List.replicate 36 0 ++ [0x00, 0xff, 0xff, 0xff, 0xff, 0x01] ++
    List.replicate 8 0 ++ [0x00, 0x00, 0x00, 0x00, 0x00, 0x00]
    ).map UInt8.ofNat).toArray


/-- Witness-stripped form of the SegWit fixture: marker, flag, and witness omitted. -/
def minimalSegwitTxidPreimage : ByteArray :=
  ByteArray.mk (([0x01, 0x00, 0x00, 0x00, 0x01] ++
    List.replicate 36 0 ++ [0x00, 0xff, 0xff, 0xff, 0xff, 0x01] ++
    List.replicate 8 0 ++ [0x00, 0x00, 0x00, 0x00, 0x00]
    ).map UInt8.ofNat).toArray

/-- SegWit parsing keeps the witness bytes on wire but strips them for txid. -/
theorem minimalSegwitTransaction_txid_preimage :
    parseOneBitcoinTransactionDetails minimalSegwitTransaction.data.toList =
      some ({ raw := minimalSegwitTransaction,
              txidPreimage := minimalSegwitTxidPreimage }, []) := by
  native_decide

/-- Legacy serialization is its own txid preimage (no witness stripping). -/
theorem minimalLegacyTransaction_txid_preimage :
    parseOneBitcoinTransactionDetails minimalLegacyTransaction.data.toList =
      some ({ raw := minimalLegacyTransaction,
              txidPreimage := minimalLegacyTransaction }, []) := by
  native_decide

/-- The structural transaction-section parser retains the stripped SegWit txid input. -/
theorem minimalSegwitBundle_details_parse :
    parseTransactionBundleDetails
      (ByteArray.mk (([0x01] ++ minimalSegwitTransaction.data.toList).toArray)) =
      some [{ raw := minimalSegwitTransaction,
              txidPreimage := minimalSegwitTxidPreimage }] := by
  native_decide


/-- Known-answer txid from the stripped 60-byte SegWit transaction encoding. -/
theorem minimalSegwitTransaction_txid_exact :
    rawTransactionId minimalSegwitTxidPreimage = ByteArray.mk #[
      0x89, 0xd3, 0xfe, 0x04, 0xe0, 0xab, 0xfd, 0x50,
      0x38, 0xd4, 0xc2, 0x6d, 0x89, 0x35, 0xe3, 0xfe,
      0xff, 0x11, 0x22, 0xb4, 0x29, 0xc5, 0xf8, 0xfb,
      0x4e, 0xfb, 0x74, 0xd1, 0x2f, 0x4d, 0xe7, 0x3d
    ] := by
  native_decide

/-- Known-answer wtxid from the full 65-byte SegWit wire serialization. -/
theorem minimalSegwitTransaction_wtxid_exact :
    rawTransactionId minimalSegwitTransaction = ByteArray.mk #[
      0x43, 0xed, 0xda, 0x90, 0x5d, 0x06, 0xa0, 0xec,
      0xcd, 0x7e, 0x88, 0x66, 0x96, 0x94, 0x07, 0x74,
      0x36, 0x76, 0xb4, 0xc0, 0x8d, 0x99, 0x89, 0x1b,
      0x0f, 0xaa, 0x05, 0x07, 0xd5, 0xa8, 0x3b, 0xfb
    ] := by
  native_decide


/-- Truncated 16-bit CompactSize form is rejected. -/
theorem compactSize_parser_rejects_truncated_fd :
    decodeCompactSize [0xfd, 0x01] = none := by
  rfl

/-- Truncated 32-bit CompactSize form is rejected. -/
theorem compactSize_parser_rejects_truncated_fe :
    decodeCompactSize [0xfe, 0x01, 0x00, 0x00] = none := by
  rfl

/-- Truncated 64-bit CompactSize form is rejected. -/
theorem compactSize_parser_rejects_truncated_ff :
    decodeCompactSize [0xff, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00] = none := by
  rfl

/-- The 0xFE form rejects a value that belongs in the 0xFD form. -/
theorem compactSize_parser_rejects_noncanonical_fe :
    decodeCompactSize [0xfe, 0xff, 0xff, 0x00, 0x00] = none := by
  native_decide

/-- The 0xFF form rejects a value that belongs in the 0xFE form. -/
theorem compactSize_parser_rejects_noncanonical_ff :
    decodeCompactSize [0xff, 0xff, 0xff, 0xff, 0xff, 0x00, 0x00, 0x00, 0x00] = none := by
  native_decide

/-- Unknown SegWit flag bits are rejected rather than silently ignored. -/
theorem unknownSegwitFlag_rejected :
    parseTxInputCount [0x00, 0x02, 0x01] = none := by
  rfl

theorem superfluousWitnessTransaction_rejected :
    parseOneBitcoinTransaction superfluousWitnessTransaction.data.toList = none := by
  native_decide

/-- Emit a completed Channel-37 telemetry record with its raw block tx section. -/
def emitM311TransactionStreamCandidate
    (telemetry : Telemetry.V7.Channel37.RotorTelemetry)
    (transactionSection : ByteArray) :
    Telemetry.V7.Verification.Candidate :=
  Telemetry.V7.Verification.emitCandidateWithPayload telemetry transactionSection

/-- The direct emission path retains the exact rotor nonce. -/
theorem emitM311TransactionStreamCandidate_nonce
    (telemetry : Telemetry.V7.Channel37.RotorTelemetry)
    (transactionSection : ByteArray) :
    (emitM311TransactionStreamCandidate telemetry transactionSection).nonce =
      telemetry.nonce := by
  rfl

/-- The direct emission path retains the exact serialized block transaction section. -/
theorem emitM311TransactionStreamCandidate_payload
    (telemetry : Telemetry.V7.Channel37.RotorTelemetry)
    (transactionSection : ByteArray) :
    (emitM311TransactionStreamCandidate telemetry transactionSection).payload =
      transactionSection := by
  rfl

/-- Run the structural parser and independent consensus gate on emitted M-311 output. -/
def checkEmittedM311TransactionStream
    (template : Header)
    (telemetry : Telemetry.V7.Channel37.RotorTelemetry)
    (transactionSection : ByteArray) : Bool :=
  checkM311TransactionStreamCandidate template
    (emitM311TransactionStreamCandidate telemetry transactionSection)

/-- Accepted emitted output has structurally parsed transactions and correct txid semantics. -/
theorem checkEmittedM311TransactionStream_sound
    (template : Header)
    (telemetry : Telemetry.V7.Channel37.RotorTelemetry)
    (transactionSection : ByteArray)
    (accepted : checkEmittedM311TransactionStream template telemetry transactionSection = true) :
    ∃ transactions,
      parseTransactionBundleDetails transactionSection = some transactions ∧
      validM311ParsedTransactionCandidate template
        (emitM311TransactionStreamCandidate telemetry transactionSection) transactions := by
  exact checkM311TransactionStreamCandidate_sound template
    (emitM311TransactionStreamCandidate telemetry transactionSection) accepted

#print axioms minimalSegwitTransaction_parses
#print axioms minimalSegwitBundle_parses
#print axioms superfluousWitnessTransaction_rejected
#print axioms emitM311TransactionStreamCandidate_nonce
#print axioms emitM311TransactionStreamCandidate_payload
#print axioms checkEmittedM311TransactionStream_sound

/-- Adjacent legacy and SegWit records are split from their own structure, in order. -/
theorem mixedLegacySegwitBundle_details_parse :
    parseTransactionBundleDetails
      (ByteArray.mk (([0x02] ++ minimalLegacyTransaction.data.toList ++
        minimalSegwitTransaction.data.toList).toArray)) =
      some [
        { raw := minimalLegacyTransaction,
          txidPreimage := minimalLegacyTransaction },
        { raw := minimalSegwitTransaction,
          txidPreimage := minimalSegwitTxidPreimage }
      ] := by
  native_decide

/-- The actual genesis coinbase transaction is recovered by the structural parser. -/
theorem genesisCoinbaseBundle_details_parse :
    parseTransactionBundleDetails genesisCoinbaseCandidate.payload =
      some [{
        raw := genesisCoinbaseRawTransaction,
        txidPreimage := genesisCoinbaseRawTransaction
      }] := by
  native_decide

/-- The parsed genesis stream satisfies the parsed-transaction verifier predicate. -/
theorem genesisCoinbaseParsedCandidate_valid :
    validM311ParsedTransactionCandidate genesisHeader genesisCoinbaseCandidate
      [{
        raw := genesisCoinbaseRawTransaction,
        txidPreimage := genesisCoinbaseRawTransaction
      }] := by
  constructor
  · rfl
  · simpa [parsedTransactionIds, rawTransactionIds] using
      genesis_coinbase_raw_candidate_valid.2.2

/-- End-to-end: raw stream parsing, txid Merkle construction, header, and PoW accept genesis. -/
theorem genesisCoinbaseStreamCandidate_accepted :
    checkM311TransactionStreamCandidate genesisHeader genesisCoinbaseCandidate = true := by
  exact checkM311TransactionStreamCandidate_complete
    genesisHeader genesisCoinbaseCandidate
    [{
      raw := genesisCoinbaseRawTransaction,
      txidPreimage := genesisCoinbaseRawTransaction
    }]
    genesisCoinbaseBundle_details_parse
    genesisCoinbaseParsedCandidate_valid

#print axioms mixedLegacySegwitBundle_details_parse
#print axioms genesisCoinbaseBundle_details_parse
#print axioms genesisCoinbaseParsedCandidate_valid
#print axioms genesisCoinbaseStreamCandidate_accepted

/-- The SegWit fixture is recognized as witness-encoded wire data. -/
theorem minimalSegwit_isSegWitWireTransaction :
    isSegWitWireTransaction minimalSegwitTransaction = true := by
  native_decide

/-- The old raw-list bridge rejects SegWit instead of treating wtxid as txid. -/
theorem legacyRawBridge_rejects_segwit_wire
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate) :
    checkM311RawTransactionCandidate template candidate
      [minimalSegwitTransaction] = false := by
  simp [checkM311RawTransactionCandidate, allLegacyTransactionWireEncodings,
    minimalSegwit_isSegWitWireTransaction]

#print axioms minimalSegwit_isSegWitWireTransaction
#print axioms legacyRawBridge_rejects_segwit_wire

end Ashlynn.M311.Bitcoin
