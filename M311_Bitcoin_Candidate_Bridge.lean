import M311_Bitcoin_SHA256d
import Telemetry.V7.Verification

/-!
M-311 nonce-to-Bitcoin-header bridge.

The current V7 emitted candidate carries a UInt32 nonce and opaque payload.
This adapter attaches that nonce to an explicitly supplied Bitcoin header
template and sends the resulting header through the independent mainnet
proof-of-work checker. It does not invent a previous hash, merkle root,
timestamp, or transaction serialization from the payload.
-/

namespace Ashlynn.M311.Bitcoin

/-- Attach an already-emitted M-311/V7 nonce to a supplied header template. -/
def headerWithM311Nonce
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate) : Header :=
  { template with nonce := candidate.nonce.toNat }

/-- Check the nonce-attached header against the independent mainnet PoW predicate. -/
def checkM311BitcoinCandidate
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate) : Bool :=
  checkMainnetProofOfWork (headerWithM311Nonce template candidate)

/-- The attached header uses exactly the nonce emitted by the candidate. -/
theorem headerWithM311Nonce_preserves_candidate_nonce
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate) :
    (headerWithM311Nonce template candidate).nonce = candidate.nonce.toNat := by
  rfl

/-- A candidate accepted by the bridge has a header satisfying mainnet PoW. -/
theorem checkM311BitcoinCandidate_sound
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (accepted : checkM311BitcoinCandidate template candidate = true) :
    validMainnetProofOfWork (headerWithM311Nonce template candidate) := by
  exact checkMainnetProofOfWork_sound _ accepted

/-- Any nonce-attached header satisfying mainnet PoW is accepted by the bridge. -/
theorem checkM311BitcoinCandidate_complete
    (template : Header)
    (candidate : Telemetry.V7.Verification.Candidate)
    (valid : validMainnetProofOfWork (headerWithM311Nonce template candidate)) :
    checkM311BitcoinCandidate template candidate = true := by
  exact checkMainnetProofOfWork_complete _ valid

end Ashlynn.M311.Bitcoin
