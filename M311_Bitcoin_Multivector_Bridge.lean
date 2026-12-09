import M311_Bitcoin_Agent_Completeness

/-!
# M-311 Bitcoin nonce-to-multivector encoding

A 32-coefficient multivector representation over the 32 basis blades of
Cl(5,0). Each coefficient stores one bit of a Bitcoin nonce. This is an
explicit representation bridge only: it does not claim that a geometric
product, spectral optimizer, or faster SHA-256d computation has been proved.
The independent Bitcoin Boolean acceptance predicate remains authoritative.
-/

namespace M311
namespace Bitcoin
namespace MultivectorBridge

open TargetBlind
open AgentCompleteness

/-- The 32 basis-blade coefficients of a Cl(5,0) multivector. -/
abbrev Multivector := Fin 32 → Int

/-- Encode the 32-bit nonce into the coefficients of the 32 basis blades. -/
def encodeNonce (n : Nonce) : Multivector :=
  fun blade => if n.val.testBit blade.val then 1 else 0

/-- Every encoded nonce coefficient is Boolean-valued. -/
theorem encoded_coefficient_is_bit (n : Nonce) (blade : Fin 32) :
    encodeNonce n blade = 0 ∨ encodeNonce n blade = 1 := by
  simp only [encodeNonce]
  split <;> simp

/-- Coefficients are nonnegative and bounded by one. -/
theorem encoded_coefficient_bounds (n : Nonce) (blade : Fin 32) :
    0 ≤ encodeNonce n blade ∧ encodeNonce n blade ≤ 1 := by
  rcases encoded_coefficient_is_bit n blade with h | h
  · rw [h]
    omega
  · rw [h]
    omega

/-- The representation has exactly 32 indexed basis-blade coefficients. -/
theorem multivector_has_32_coefficients :
    Fintype.card (Fin 32) = 32 := by
  simp

/-- Bind a logical agent to its nonce encoding and deterministic physical owner. -/
structure EncodedAgent (workerCount : Nat) (hpos : 0 < workerCount) where
  logicalAgent : Population.LogicalAgent
  nonce : Nonce
  owner : Fin workerCount := Population.physicalOwner workerCount hpos logicalAgent
  multivector : Multivector := encodeNonce nonce

/-- Every encoded agent's owner is exactly the scheduler's owner map. -/
theorem encoded_agent_owner_is_scheduler_owner
    (workerCount : Nat) (hpos : 0 < workerCount)
    (agent : EncodedAgent workerCount hpos) :
    agent.owner =
      Population.physicalOwner workerCount hpos agent.logicalAgent := by
  rfl

/-- Encoding does not replace or weaken the independent Boolean PoW test:
    a nonce is accepted exactly when the existing checker accepts it. -/
theorem multivector_encoding_preserves_acceptance
    (sha256d : BooleanState.SHA256dBits) (target : Nat)
    (headerForNonce : Nonce → BooleanState.HeaderBits)
    (controller : Entry11.FrequencyState) (n : Nonce) :
    acceptedNonce sha256d target headerForNonce controller n =
      BooleanState.evalCandidate sha256d target
        (nonceCandidate headerForNonce controller n) := by
  rfl

end MultivectorBridge
end Bitcoin
end M311
