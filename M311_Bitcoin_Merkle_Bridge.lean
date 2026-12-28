import M311_Bitcoin_Candidate_Bridge
import LeanSha256

/-!
Bitcoin transaction-Merkle bridge for M-311 candidates.

The caller supplies transaction IDs in Bitcoin's internal/wire byte order.
This module computes the Bitcoin duplicate-last Merkle reduction and places
its root into the header. It deliberately does not reinterpret the V7
candidate's opaque payload as a serialized transaction or transaction ID.
-/

namespace Ashlynn.M311.Bitcoin

/-- SHA256d of two concatenated 32-byte internal transaction hashes. -/
def merkleParent (left right : ByteArray) : ByteArray :=
  LeanSha256.hash (LeanSha256.hash (ByteArray.mk (left.data ++ right.data)))

/-- One Bitcoin Merkle-tree level, duplicating the final hash when odd. -/
def merklePairLevel : List ByteArray → List ByteArray
  | a :: b :: rest => merkleParent a b :: merklePairLevel rest
  | [a] => [merkleParent a a]
  | [] => []

/-- Fuel-bounded reduction; fuel equal to the input count is sufficient. -/
def merkleRootFuel : Nat → List ByteArray → ByteArray
  | _, [] => ByteArray.empty
  | _, [single] => single
  | 0, _ => ByteArray.empty
  | fuel + 1, hashes => merkleRootFuel fuel (merklePairLevel hashes)

/-- Bitcoin Merkle root for a nonempty ordered transaction-ID list. -/
def bitcoinMerkleRoot (transactionIds : List ByteArray) : ByteArray :=
  merkleRootFuel transactionIds.length transactionIds

/-- Boolean validity check for a nonempty list of 32-byte transaction IDs. -/
def allTransactionIdsAre32Bytes (transactionIds : List ByteArray) : Bool :=
  transactionIds.all (fun txid => decide (txid.size = 32))

def validTransactionIdsCheck (transactionIds : List ByteArray) : Bool :=
  (!transactionIds.isEmpty) &&
  allTransactionIdsAre32Bytes transactionIds &&
  decide ((bitcoinMerkleRoot transactionIds).size = 32)

def validTransactionIds (transactionIds : List ByteArray) : Prop :=
  validTransactionIdsCheck transactionIds = true

/-- Boolean header-shape check: scalar bounds and two 32-byte hash fields. -/
def validHeaderShapeCheck (h : Header) : Bool :=
  decide (h.version < 2^32) &&
  decide (h.timestamp < 2^32) &&
  decide (h.nBits < 2^32) &&
  decide (h.nonce < 2^32) &&
  decide (h.previousBlockHashWire.length = 32) &&
  decide (h.merkleRootWire.length = 32)

def validHeaderShape (h : Header) : Prop :=
  validHeaderShapeCheck h = true

/-- Attach the candidate nonce and computed transaction Merkle root. -/
def headerWithM311Transactions
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactionIds : List ByteArray) : Header :=
  { template with
    merkleRootWire := (bitcoinMerkleRoot transactionIds).data.toList
    nonce := candidate.nonce.toNat }

/-- The full bridge predicate: well-formed 80-byte header, valid IDs, and PoW. -/
def validM311TransactionCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactionIds : List ByteArray) : Prop :=
  let h := headerWithM311Transactions template candidate transactionIds
  validTransactionIds transactionIds ∧
  validHeaderShape h ∧
  validMainnetProofOfWork h

/-- Executable check of transaction-list validity, header shape, and mainnet PoW. -/
def checkM311TransactionCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactionIds : List ByteArray) : Bool :=
  let h := headerWithM311Transactions template candidate transactionIds
  validTransactionIdsCheck transactionIds &&
    validHeaderShapeCheck h &&
    checkMainnetProofOfWork h

/-- A successful transaction bridge check implies the complete predicate. -/
theorem checkM311TransactionCandidate_sound
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactionIds : List ByteArray)
    (accepted : checkM311TransactionCandidate template candidate transactionIds = true) :
    validM311TransactionCandidate template candidate transactionIds := by
  simp only [checkM311TransactionCandidate, Bool.and_eq_true] at accepted
  rcases accepted with ⟨⟨htx, hshape⟩, hpow⟩
  exact ⟨htx, hshape, checkMainnetProofOfWork_sound _ hpow⟩

/-- Every candidate satisfying the complete predicate is accepted. -/
theorem checkM311TransactionCandidate_complete
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactionIds : List ByteArray)
    (valid : validM311TransactionCandidate template candidate transactionIds) :
    checkM311TransactionCandidate template candidate transactionIds = true := by
  rcases valid with ⟨htx, hshape, hpow⟩
  change validTransactionIdsCheck transactionIds = true at htx
  change validHeaderShapeCheck
    (headerWithM311Transactions template candidate transactionIds) = true at hshape
  simp [checkM311TransactionCandidate, htx, hshape,
    checkMainnetProofOfWork_complete _ hpow]

/-- The transaction bridge always installs the computed Merkle-root bytes. -/
theorem headerWithM311Transactions_merkle_root
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactionIds : List ByteArray) :
    (headerWithM311Transactions template candidate transactionIds).merkleRootWire =
      (bitcoinMerkleRoot transactionIds).data.toList := by
  rfl

/-- The transaction bridge preserves the M-311-emitted nonce. -/
theorem headerWithM311Transactions_nonce
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (transactionIds : List ByteArray) :
    (headerWithM311Transactions template candidate transactionIds).nonce =
      candidate.nonce.toNat := by
  rfl

end Ashlynn.M311.Bitcoin
