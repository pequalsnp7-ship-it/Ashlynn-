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

/-- The upward crossing and hysteresis release threshold are disjoint. -/
private theorem crossing_not_release (f : ℚ)
    (h : channelCrossing ≤ f) (hr : f ≤ releaseThreshold) : False := by
  have hc : (2944 : ℚ) / 5 ≤ f := by
    simpa [channelCrossing] using h
  have hrel : f ≤ (2355 : ℚ) / 4 := by
    calc
      f ≤ releaseThreshold := hr
      _ = (2355 : ℚ) / 4 := by
        norm_num [releaseThreshold, channelCrossing, hysteresis]
  have hgap : (2355 : ℚ) / 4 < (2944 : ℚ) / 5 := by norm_num
  exact (not_le_of_gt hgap) (le_trans hc hrel)

/--
SEB mode update:
* low -> high at or above the 588.8 crossing;
* high -> low only at or below 588.75;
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

/-- The calibrated IHO band has exact width 3/10. -/
theorem iho_band_width_exact : ihoUpper - ihoLower = (3 : ℚ) / 10 := by
  norm_num [ihoUpper, ihoLower]

/-- The IHO admissible interval is nonempty (4.2 is an admissible endpoint). -/
theorem iho_band_nonempty : ∃ x : ℚ, ihoLower ≤ x ∧ x ≤ ihoUpper := by
  exact ⟨ihoLower, le_rfl, by norm_num [ihoLower, ihoUpper]⟩

/-- Exact hysteresis gap: the release point lies strictly below the upward crossing. -/
theorem hysteresis_gap_exact :
    channelCrossing - releaseThreshold = hysteresis := by
  unfold releaseThreshold
  ring

/-- With fixed input frequency, one SEB mode update is idempotent.
    This captures stateful hysteresis without asserting physical convergence. -/
theorem nextMode_idempotent (m : FrequencyMode) (f : ℚ) :
    nextMode (nextMode m f) f = nextMode m f := by
  cases m
  · by_cases h : channelCrossing ≤ f
    · have hr : ¬ f ≤ releaseThreshold := by
        intro hr
        exact crossing_not_release f h hr
      simp [nextMode, h, hr]
    · simp [nextMode, h]
  · by_cases hr : f ≤ releaseThreshold
    · have h : ¬ channelCrossing ≤ f := by
        intro h
        exact crossing_not_release f h hr
      simp [nextMode, h, hr]
    · simp [nextMode, hr]

/-- Every SEB transition lands in the exact IHO band. -/
theorem seb_transition_iho_admissible {a b : FrequencyState}
    (h : SEBTransition a b) : IHOAdmissible b := h.2.2.2

/-- Every SEB transition lands in a frequency-admissible state. -/
theorem seb_transition_frequency_admissible {a b : FrequencyState}
    (h : SEBTransition a b) : FrequencyAdmissible b := h.2.1

/-- The controller's exact calibration constants require no axioms. -/
theorem calibration_constants_exact :
    channelStart = (72 : ℚ) / 5 ∧
    channelCrossing = (2944 : ℚ) / 5 ∧
    multiplierLow = 32 ∧ multiplierHigh = (67 : ℚ) / 2 ∧
    hysteresis = (1 : ℚ) / 20 := by
  norm_num [channelStart, channelCrossing, multiplierLow,
    multiplierHigh, hysteresis]

end Entry11
end Bitcoin
end M311
