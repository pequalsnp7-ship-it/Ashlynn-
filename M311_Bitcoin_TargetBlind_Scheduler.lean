import M311_Bitcoin_Scalable_Population

/-!
# M-311 target-blind Bitcoin nonce partition

This module formalizes a deterministic, target-blind partition of the 32-bit
Bitcoin header nonce space across a bounded number of physical agents.

The schedule receives no target, digest, or hash-result input. Every nonce is
assigned to exactly one worker by modulo ownership. This proves non-overlapping
work allocation, not a cryptographic advantage or polynomial-time mining.
-/

namespace M311
namespace Bitcoin
namespace TargetBlind

/-- Bitcoin header nonce domain: all 2^32 serialized nonce values. -/
def nonceSpace : Nat := 2 ^ 32
abbrev Nonce := Fin nonceSpace

/-- A worker owns a nonce according to deterministic modulo partitioning. -/
def nonceOwner (workerCount : Nat) (hpos : 0 < workerCount)
    (nonce : Nonce) : Fin workerCount :=
  ⟨nonce.val % workerCount, Nat.mod_lt _ hpos⟩

/-- The ownership predicate is a partition: worker equals the unique owner. -/
def ownsNonce (workerCount : Nat) (hpos : 0 < workerCount)
    (worker : Fin workerCount) (nonce : Nonce) : Prop :=
  worker = nonceOwner workerCount hpos nonce

/-- Every nonce has at least one owner. -/
theorem every_nonce_has_owner
    (workerCount : Nat) (hpos : 0 < workerCount) (nonce : Nonce) :
    ∃ worker : Fin workerCount,
      ownsNonce workerCount hpos worker nonce :=
  ⟨nonceOwner workerCount hpos nonce, rfl⟩

/-- Every nonce has exactly one owner. -/
theorem every_nonce_has_unique_owner
    (workerCount : Nat) (hpos : 0 < workerCount) (nonce : Nonce) :
    ∃! worker : Fin workerCount,
      ownsNonce workerCount hpos worker nonce := by
  refine ⟨nonceOwner workerCount hpos nonce, rfl, ?_⟩
  intro worker hworker
  exact hworker

/-- No nonce can be assigned to two distinct workers. -/
theorem nonce_ownership_disjoint
    (workerCount : Nat) (hpos : 0 < workerCount)
    (w₁ w₂ : Fin workerCount) (nonce : Nonce)
    (h₁ : ownsNonce workerCount hpos w₁ nonce)
    (h₂ : ownsNonce workerCount hpos w₂ nonce) :
    w₁ = w₂ := by
  rw [h₁, h₂]

/-- The schedule is defined only by worker count and nonce identity.
    No target, digest, or hash output is an input to this function. -/
def schedule (workerCount : Nat) (hpos : 0 < workerCount)
    (nonce : Nonce) : Fin workerCount :=
  nonceOwner workerCount hpos nonce

/-- Repeated evaluation of the scheduler is deterministic. -/
theorem schedule_deterministic
    (workerCount : Nat) (hpos : 0 < workerCount) (nonce : Nonce) :
    schedule workerCount hpos nonce =
      schedule workerCount hpos nonce := rfl

/-- The scheduler is valid for every deployment size in the M-311 envelope. -/
theorem schedule_valid_for_physical_count
    (workerCount : Nat) (h : Population.ValidPhysicalCount workerCount)
    (nonce : Nonce) :
    (schedule workerCount (Nat.lt_of_lt_of_le Nat.zero_lt_one h.1) nonce).val < workerCount :=
  (schedule workerCount (Nat.lt_of_lt_of_le Nat.zero_lt_one h.1) nonce).isLt

/-- The nonce domain contains exactly 2^32 distinct nonce values. -/
theorem nonce_space_cardinality :
    Fintype.card Nonce = 2 ^ 32 := by
  simp [Nonce, nonceSpace]

/-- A complete traversal of the nonce domain assigns every value exactly once
    at the logical level; physical execution speed is not asserted. -/
theorem nonce_domain_finite :
    Fintype.card Nonce = 4_294_967_296 := by
  norm_num [Nonce, nonceSpace]

end TargetBlind
end Bitcoin
end M311
