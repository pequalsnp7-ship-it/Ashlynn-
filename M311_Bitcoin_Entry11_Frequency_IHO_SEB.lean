import Mathlib

namespace M311
namespace Bitcoin
namespace Entry11

/-!
Entry 11: Channel 37 frequency, IHO, and SEB transition specification.

This is a formal controller specification, not evidence that a frequency
selection changes SHA-256d output probabilities or improves Bitcoin mining.
The consensus predicate remains independent and exact.
-/

abbrev Header := Fin 80 → UInt8
abbrev Target := ℕ

/-- Exact user-specified Channel 37 calibration values. -/
def channelStart : ℚ := 72 / 5
def channelCrossing : ℚ := 2944 / 5
def multiplierLow : ℚ := 32
def multiplierHigh : ℚ := 67 / 2
def hysteresis : ℚ := 1 / 20

/-- IHO calibration interval and exact reference ratio. -/
def ihoLower : ℚ := 21 / 5
def ihoUpper : ℚ := 9 / 2
def ihoReference : ℚ := 8935 / 10000

/-- Two controller modes; the multiplier is determined by the mode. -/
inductive FrequencyMode where
  | low
  | high
  deriving DecidableEq, Repr

def modeMultiplier : FrequencyMode → ℚ
  | .low => multiplierLow
  | .high => multiplierHigh

structure FrequencyState where
  frequency : ℚ
  mode : FrequencyMode
  multiplier : ℚ
  cycle : ℕ
  ihoIndex : ℚ
  deriving DecidableEq, Repr

/-- The crossing is a transition point, not an upper frequency ceiling. -/
def FrequencyAdmissible (s : FrequencyState) : Prop :=
  channelStart ≤ s.frequency ∧
  s.multiplier = modeMultiplier s.mode

/-- IHO band membership, represented exactly over rationals. -/
def IHOAdmissible (s : FrequencyState) : Prop :=
  ihoLower ≤ s.ihoIndex ∧ s.ihoIndex ≤ ihoUpper

def EntryAdmissible (s : FrequencyState) : Prop :=
  FrequencyAdmissible s ∧ IHOAdmissible s

/-- Hysteresis release threshold: 588.8 - 0.05 = 588.75. -/
def releaseThreshold : ℚ := channelCrossing - hysteresis

/--
SEB mode update:
* low -> high at or above the 588.8 crossing;
* high -> low at or below 588.75;
* otherwise retain the prior mode.
This is a Schmitt-trigger-style hysteresis rule.
-/
def nextMode (current : FrequencyMode) (nextFrequency : ℚ) : FrequencyMode :=
  match current with
  | .low => if channelCrossing ≤ nextFrequency then .high else .low
  | .high => if nextFrequency ≤ releaseThreshold then .low else .high

/-- SEB transition: monotone cycle, valid next IHO state, and correct mode update. -/
def SEBTransition (a b : FrequencyState) : Prop :=
  a.cycle ≤ b.cycle ∧
  FrequencyAdmissible b ∧
  b.mode = nextMode a.mode b.frequency ∧
  IHOAdmissible b

theorem seb_cycle_monotone {a b : FrequencyState}
    (h : SEBTransition a b) : a.cycle ≤ b.cycle := h.1

theorem seb_preserves_entry_admissible {a b : FrequencyState}
    (h : SEBTransition a b) : EntryAdmissible b := by
  exact ⟨h.2.1, h.2.2.2⟩

theorem seb_uses_crossing_and_hysteresis
    (f : ℚ) :
    nextMode .low f = (if channelCrossing ≤ f then .high else .low) ∧
    nextMode .high f = (if f ≤ releaseThreshold then .low else .high) := by
  constructor <;> rfl

/-- Regression test: the exact 588.8 point engages the controller. -/
theorem seb_crossing_point_engages :
    nextMode .low channelCrossing = .high := by
  simp [nextMode]

/-- Regression test: exactly 588.75 releases an engaged controller. -/
theorem seb_release_equality_holds :
    nextMode .high releaseThreshold = .low := by
  simp [nextMode]

/-- Regression test: release occurs immediately below 588.75. -/
theorem seb_release_below_boundary :
    ∀ f : ℚ, f < releaseThreshold →
      nextMode .high f = .low := by
  intro f hf
  have hle : f ≤ releaseThreshold := le_of_lt hf
  simp [nextMode, hle]

/-- Regression test: strict interior of the hysteresis band preserves either prior mode. -/
theorem seb_hysteresis_band_holds :
    ∀ f : ℚ, releaseThreshold < f → f < channelCrossing →
      nextMode .low f = .low ∧ nextMode .high f = .high := by
  intro f hlo hhi
  simp [nextMode, not_le.mpr hhi, not_le.mpr hlo]

theorem release_threshold_exact :
    releaseThreshold = (11775 : ℚ) / 20 := by
  norm_num [releaseThreshold, channelCrossing, hysteresis]

theorem crossing_is_not_a_ceiling :
    ∀ f : ℚ, channelCrossing ≤ f →
      (∃ g : ℚ, f < g) := by
  intro f hf
  exact ⟨f + 1, by linarith⟩

/-- The mode determines the calibrated multiplier exactly. -/
theorem multiplier_low_exact :
    modeMultiplier .low = 32 := by
  norm_num [modeMultiplier, multiplierLow]

theorem multiplier_high_exact :
    modeMultiplier .high = (67 : ℚ) / 2 := by
  norm_num [modeMultiplier, multiplierHigh]

/-- At the upward crossing, the controller engages the 33.5 multiplier. -/
theorem seb_crossing_selects_high_multiplier :
    modeMultiplier (nextMode .low channelCrossing) = (67 : ℚ) / 2 := by
  simp [nextMode, modeMultiplier, multiplierHigh]

/-- At the release boundary, the controller returns to multiplier 32. -/
theorem seb_release_selects_low_multiplier :
    modeMultiplier (nextMode .high releaseThreshold) = 32 := by
  simp [nextMode, modeMultiplier, multiplierLow]

/-- IHO/SEB controller admissibility does not imply a valid block. -/
def SHA256dMeetsTarget
    (hashAsInteger : Header → ℕ)
    (target : Target)
    (header : Header) : Prop :=
  hashAsInteger header ≤ target

structure Candidate where
  header : Header
  controller : FrequencyState

/--
Consensus acceptance requires both a well-formed controller state and an
independent SHA-256d target check. This definition does not implement SHA-256d.
-/
def ConsensusCandidate
    (hashAsInteger : Header → ℕ)
    (target : Target)
    (c : Candidate) : Prop :=
  EntryAdmissible c.controller ∧
  SHA256dMeetsTarget hashAsInteger target c.header

theorem consensus_requires_independent_hash_check
    {hashAsInteger : Header → ℕ} {target : Target} {c : Candidate}
    (h : ConsensusCandidate hashAsInteger target c) :
    SHA256dMeetsTarget hashAsInteger target c.header := h.2

theorem iho_reference_exact :
    ihoReference = (1787 : ℚ) / 2000 := by
  norm_num [ihoReference]

end Entry11
end Bitcoin
end M311
