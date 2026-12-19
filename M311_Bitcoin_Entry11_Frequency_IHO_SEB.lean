import Mathlib

namespace M311
namespace Bitcoin
namespace Entry11

/-
Entry 11: Channel 37 frequency, IHO, and SEB transition specification.

This is a formal controller specification, not evidence that a frequency
selection changes SHA-256d output probabilities or improves Bitcoin mining.
The consensus predicate remains independent and exact.
-/

abbrev Header := Fin 80 → UInt8
abbrev Target := ℕ

def channelStart : ℚ := 72 / 5
def channelCrossing : ℚ := 2944 / 5
def multiplierLow : ℚ := 32
def multiplierHigh : ℚ := 67 / 2
def hysteresis : ℚ := 1 / 20

def ihoLower : ℚ := 21 / 5
def ihoUpper : ℚ := 9 / 2
def ihoReference : ℚ := 8935 / 10000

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

def FrequencyAdmissible (s : FrequencyState) : Prop :=
  channelStart ≤ s.frequency ∧
  s.multiplier = modeMultiplier s.mode

def IHOAdmissible (s : FrequencyState) : Prop :=
  ihoLower ≤ s.ihoIndex ∧ s.ihoIndex ≤ ihoUpper

def EntryAdmissible (s : FrequencyState) : Prop :=
  FrequencyAdmissible s ∧ IHOAdmissible s

def releaseThreshold : ℚ := channelCrossing - hysteresis

def nextMode (current : FrequencyMode) (nextFrequency : ℚ) : FrequencyMode :=
  match current with
  | .low => if channelCrossing ≤ nextFrequency then .high else .low
  | .high => if nextFrequency ≤ releaseThreshold then .low else .high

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
    ∀ f : ℚ, channelCrossing ≤ f → (∃ g : ℚ, f < g) := by
  intro f hf
  exact ⟨f + 1, by linarith⟩

theorem multiplier_low_exact : modeMultiplier .low = 32 := by
  norm_num [modeMultiplier, multiplierLow]

theorem multiplier_high_exact :
    modeMultiplier .high = (67 : ℚ) / 2 := by
  norm_num [modeMultiplier, multiplierHigh]

def SHA256dMeetsTarget
    (hashAsInteger : Header → ℕ)
    (target : Target)
    (header : Header) : Prop :=
  hashAsInteger header ≤ target

structure Candidate where
  header : Header
  controller : FrequencyState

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

theorem iho_band_width_exact : ihoUpper - ihoLower = (3 : ℚ) / 10 := by
  norm_num [ihoUpper, ihoLower]

theorem iho_band_nonempty :
    ∃ x : ℚ, ihoLower ≤ x ∧ x ≤ ihoUpper := by
  exact ⟨ihoLower, le_rfl, by norm_num [ihoLower, ihoUpper]⟩

theorem hysteresis_gap_exact :
    channelCrossing - releaseThreshold = hysteresis := by
  unfold releaseThreshold
  ring

/-- A rational separation lemma for the upward and downward thresholds. -/
theorem release_below_crossing :
    releaseThreshold < channelCrossing := by
  norm_num [releaseThreshold, channelCrossing, hysteresis]

theorem nextMode_idempotent (m : FrequencyMode) (f : ℚ) :
    nextMode (nextMode m f) f = nextMode m f := by
  have hgap := release_below_crossing
  cases m
  · by_cases h : channelCrossing ≤ f
    · have hnot : ¬ f ≤ releaseThreshold := by
        intro hr
        have hle : channelCrossing ≤ releaseThreshold := le_trans h hr
        exact (not_le_of_gt hgap) hle
      simp [nextMode, h, hnot]
    · simp [nextMode, h]
  · by_cases hr : f ≤ releaseThreshold
    · have hnot : ¬ channelCrossing ≤ f := by
        intro hc
        have hle : channelCrossing ≤ releaseThreshold := le_trans hc hr
        exact (not_le_of_gt hgap) hle
      simp [nextMode, hr, hnot]
    · simp [nextMode, hr]

theorem seb_transition_iho_admissible {a b : FrequencyState}
    (h : SEBTransition a b) : IHOAdmissible b := h.2.2.2

theorem seb_transition_frequency_admissible {a b : FrequencyState}
    (h : SEBTransition a b) : FrequencyAdmissible b := h.2.1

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
