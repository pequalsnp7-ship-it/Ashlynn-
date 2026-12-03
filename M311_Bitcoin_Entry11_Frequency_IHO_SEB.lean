import Mathlib

namespace M311
namespace Bitcoin
namespace Entry11

/-!
Entry 11: frequency/IHO/SEB formal specification.

This file formalizes calibration values as parameters and the admissibility
contract. It does NOT claim that resonance predicts SHA256d preimages or that
the contract proves mining acceleration. The SHA256d predicate remains an
independent consensus verifier obligation.
-/

abbrev Header := Fin 80 → UInt8
abbrev Target := ℕ

/-- User-specified Channel 37 calibration values (exact rationals). -/
def channelStart : ℚ := 14.4
def channelCrossing : ℚ := 588.8
def multiplierLow : ℚ := 32
def multiplierHigh : ℚ := 33.5
def hysteresis : ℚ := 0.05

/-- IHO calibration band previously specified for the M-311 framework. -/
def ihoLower : ℚ := 4.2
def ihoUpper : ℚ := 4.5
def ihoReference : ℚ := 8935 / 10000

structure FrequencyState where
  frequency : ℚ
  multiplier : ℚ
  cycle : ℕ
  ihoIndex : ℚ
  deriving DecidableEq, Repr

/-- Calibration admissibility; no physical efficacy is implied. -/
def FrequencyAdmissible (s : FrequencyState) : Prop :=
  channelStart ≤ s.frequency ∧
  s.frequency ≤ channelCrossing ∧
  (s.multiplier = multiplierLow ∨ s.multiplier = multiplierHigh)

/-- IHO band membership, expressed exactly over rationals. -/
def IHOAdmissible (s : FrequencyState) : Prop :=
  ihoLower ≤ s.ihoIndex ∧ s.ihoIndex ≤ ihoUpper

/-- Entry 11 state is admissible only when frequency and IHO constraints hold. -/
def EntryAdmissible (s : FrequencyState) : Prop :=
  FrequencyAdmissible s ∧ IHOAdmissible s

/--
SEB transition contract: cycle is monotone, and the destination remains
within the calibrated frequency/IHO admissibility region.
-/
def SEBTransition (a b : FrequencyState) : Prop :=
  a.cycle ≤ b.cycle ∧ EntryAdmissible b

theorem seb_preserves_entry_admissible
    {a b : FrequencyState}
    (h : SEBTransition a b) : EntryAdmissible b := h.2

theorem seb_cycle_monotone
    {a b : FrequencyState}
    (h : SEBTransition a b) : a.cycle ≤ b.cycle := h.1

/-- Header hash predicate is intentionally supplied by an independent checker. -/
def SHA256dMeetsTarget
    (hashAsInteger : Header → ℕ)
    (target : Target)
    (header : Header) : Prop :=
  hashAsInteger header ≤ target

/-- Candidate carries a header and its controller state. -/
structure Candidate where
  header : Header
  controller : FrequencyState

/--
Acceptance contract: controller admissibility AND independently checked
SHA256d target predicate. Frequency/IHO/SEB alone cannot imply acceptance.
-/
def ConsensusCandidate
    (hashAsInteger : Header → ℕ)
    (target : Target)
    (c : Candidate) : Prop :=
  EntryAdmissible c.controller ∧
  SHA256dMeetsTarget hashAsInteger target c.header

theorem consensus_requires_hash_check
    {hashAsInteger : Header → ℕ}
    {target : Target}
    {c : Candidate}
    (h : ConsensusCandidate hashAsInteger target c) :
    SHA256dMeetsTarget hashAsInteger target c.header := h.2

/-- The 0.8935 reference is represented exactly, not as a floating point. -/
theorem iho_reference_exact :
    ihoReference = (1787 : ℚ) / 2000 := by
  norm_num [ihoReference]

end Entry11
end Bitcoin
end M311
