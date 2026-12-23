import M311_Bitcoin_Entry11_Frequency_IHO_SEB

/-!
# M-311 Bitcoin block problem: Boolean-state encoding

The candidate header is represented by exactly 640 Boolean variables (80 bytes).
The SHA-256d implementation is an explicit input function to the checker. This
separates the Boolean problem specification from the cryptographic implementation
and prevents a placeholder hash from being mistaken for Bitcoin consensus.

Digest bits use least-significant-bit-first integer significance. A future
SHA-256d refinement must prove that its byte serialization and digest conversion
agree with this convention and Bitcoin Core's consensus comparison.

This file specifies and proves the Boolean acceptance contract. It does NOT
claim a polynomial-time candidate finder, a SHA-256d implementation, or a
polynomial-time mining algorithm.
-/

namespace M311
namespace Bitcoin
namespace BooleanState

/-- 80-byte Bitcoin block header represented as 640 Boolean variables. -/
abbrev HeaderBits := Fin 640 → Bool

/-- A 256-bit digest, indexed by integer bit significance (bit zero is LSB). -/
abbrev DigestBits := Fin 256 → Bool

/-- Convert a finite Boolean bit-vector to its unsigned natural-number value. -/
def bitsToNat {n : Nat} (bits : Fin n → Bool) : Nat :=
  ∑ i : Fin n, if bits i then 2 ^ i.val else 0

/-- The numeric value of a 256-bit digest under the declared LSB-first convention. -/
def digestValue (digest : DigestBits) : Nat :=
  bitsToNat digest

/-- A Boolean-state block candidate couples header bits with its NSIS controller state. -/
structure CandidateState where
  header : HeaderBits
  controller : Entry11.FrequencyState

/-- The cryptographic implementation is supplied by the independently tested SHA-256d layer. -/
abbrev SHA256dBits := HeaderBits → DigestBits

/-- Boolean consensus target predicate, parameterized by the real SHA-256d implementation. -/
def hashMeetsTarget (sha256d : SHA256dBits)
    (target : Nat) (header : HeaderBits) : Bool :=
  decide (digestValue (sha256d header) ≤ target)

/-- Controller admissibility is converted to a Boolean decision. -/
noncomputable def controllerAdmissible (s : Entry11.FrequencyState) : Bool := by
  classical
  exact decide (Entry11.EntryAdmissible s)

/-- Full Boolean acceptance state: controller constraints AND independent hash target check. -/
noncomputable def evalCandidate (sha256d : SHA256dBits) (target : Nat)
    (candidate : CandidateState) : Bool := by
  classical
  exact
    controllerAdmissible candidate.controller &&
      hashMeetsTarget sha256d target candidate.header

/-- Propositional meaning of an accepted Boolean candidate. -/
def CandidateValid (sha256d : SHA256dBits) (target : Nat)
    (candidate : CandidateState) : Prop :=
  Entry11.EntryAdmissible candidate.controller ∧
    digestValue (sha256d candidate.header) ≤ target

/-- Boolean checker correctness: true means precisely controller-valid and target-valid. -/
theorem evalCandidate_correct
    (sha256d : SHA256dBits) (target : Nat)
    (candidate : CandidateState) :
    evalCandidate sha256d target candidate = true ↔
      CandidateValid sha256d target candidate := by
  classical
  simp [evalCandidate, controllerAdmissible, hashMeetsTarget,
    CandidateValid]

/-- Soundness: every accepted Boolean state satisfies both independent conditions. -/
theorem boolean_candidate_sound
    (sha256d : SHA256dBits) (target : Nat)
    (candidate : CandidateState)
    (h : evalCandidate sha256d target candidate = true) :
    CandidateValid sha256d target candidate :=
  (evalCandidate_correct sha256d target candidate).mp h

/-- Completeness of the checker for a supplied valid candidate. -/
theorem boolean_candidate_complete
    (sha256d : SHA256dBits) (target : Nat)
    (candidate : CandidateState)
    (h : CandidateValid sha256d target candidate) :
    evalCandidate sha256d target candidate = true :=
  (evalCandidate_correct sha256d target candidate).mpr h

/-- The candidate space is exactly the set of 640-bit Boolean header states. -/
theorem header_state_has_640_bits :
    Fintype.card HeaderBits = 2 ^ 640 := by
  simp [HeaderBits, Fintype.card_fun]

/-- The digest representation has exactly 256 Boolean bits. -/
theorem digest_state_has_256_bits :
    Fintype.card DigestBits = 2 ^ 256 := by
  simp [DigestBits, Fintype.card_fun]

/-- A valid controller state alone is not sufficient for block acceptance. -/
theorem controller_alone_not_the_consensus_spec
    (sha256d : SHA256dBits) (target : Nat)
    (candidate : CandidateState)
    (h : evalCandidate sha256d target candidate = true) :
    digestValue (sha256d candidate.header) ≤ target :=
  (boolean_candidate_sound sha256d target candidate h).2

end BooleanState
end Bitcoin
end M311
