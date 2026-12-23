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
  multivector : Multivector := encodeNonce nonce

/-- The owner is derived from the scheduler, never stored as an overrideable field. -/
def encodedAgentOwner
    (workerCount : Nat) (hpos : 0 < workerCount)
    (agent : EncodedAgent workerCount hpos) : Fin workerCount :=
  Population.physicalOwner workerCount hpos agent.logicalAgent

/-- Every encoded agent's owner is exactly the scheduler's owner map. -/
theorem encoded_agent_owner_is_scheduler_owner
    (workerCount : Nat) (hpos : 0 < workerCount)
    (agent : EncodedAgent workerCount hpos) :
    encodedAgentOwner workerCount hpos agent =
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

/-- Number of basis-vector swaps needed to order the concatenated blades.
    The Euclidean Cl(5,0) metric contributes no negative square factors. -/
def bladeCrossingCount (a b : Fin 32) : Nat :=
  ((List.range 5).flatMap fun i =>
    (List.range 5).filter fun j =>
      (i > j) && a.val.testBit i && b.val.testBit j).length

/-- The sign in the Euclidean geometric product of two basis blades. -/
def bladeProductSign (a b : Fin 32) : Int :=
  if bladeCrossingCount a b % 2 = 0 then 1 else -1

/-- Coefficient contributed by basis blade a times basis blade b
    to output blade c. Blade identity is symmetric difference (bitwise XOR). -/
def basisBladeProductCoefficient (a b c : Fin 32) : Int :=
  if Nat.xor a.val b.val = c.val then bladeProductSign a b else 0

/-- Full bilinear geometric product on the 32-dimensional Cl(5,0)
    coefficient representation. This is an executable algebraic operation;
    it is not asserted to accelerate or replace Bitcoin SHA-256d. -/
def geometricProduct (x y : Multivector) : Multivector :=
  fun c =>
    ∑ a : Fin 32, ∑ b : Fin 32,
      basisBladeProductCoefficient a b c * x a * y b

/-- A basis-blade product has support only at the XOR blade index. -/
theorem basis_product_off_support (a b c : Fin 32)
    (h : Nat.xor a.val b.val ≠ c.val) :
    basisBladeProductCoefficient a b c = 0 := by
  simp [basisBladeProductCoefficient, h]

/-- The geometric product is zero when its right operand is zero. -/
theorem geometric_product_zero_right (x : Multivector) :
    geometricProduct x (fun _ => 0) = fun _ => 0 := by
  funext c
  simp [geometricProduct]

end MultivectorBridge
end Bitcoin
end M311
