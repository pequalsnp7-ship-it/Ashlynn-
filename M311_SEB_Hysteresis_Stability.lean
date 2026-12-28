import M311_Bitcoin_Entry11_Frequency_IHO_SEB

/-!
# Salinger–Einstein Bridge: hysteresis stability lemmas

These theorems formalize the controller's deadband exactly. They prove
that a frequency strictly between the release and crossing thresholds
cannot change the current mode. They do not claim global SAT progress
or termination of the population dynamics.
-/

namespace M311
namespace Bitcoin
namespace Entry11

/-- The open hysteresis band between the release and crossing thresholds. -/
def InHysteresisBand (frequency : ℚ) : Prop :=
  releaseThreshold < frequency ∧ frequency < channelCrossing

/-- Inside the deadband, low mode remains low. -/
theorem seb_deadband_preserves_low
    (frequency : ℚ)
    (h : InHysteresisBand frequency) :
    nextMode .low frequency = .low := by
  have hnot : ¬ channelCrossing ≤ frequency :=
    not_le_of_gt h.2
  simp [nextMode, hnot]

/-- Inside the deadband, high mode remains high. -/
theorem seb_deadband_preserves_high
    (frequency : ℚ)
    (h : InHysteresisBand frequency) :
    nextMode .high frequency = .high := by
  have hnot : ¬ frequency ≤ releaseThreshold :=
    not_le_of_gt h.1
  simp [nextMode, hnot]

/-- The SEB mode is invariant throughout the open hysteresis band. -/
theorem seb_deadband_mode_invariant
    (mode : FrequencyMode)
    (frequency : ℚ)
    (h : InHysteresisBand frequency) :
    nextMode mode frequency = mode := by
  cases mode with
  | low => exact seb_deadband_preserves_low frequency h
  | high => exact seb_deadband_preserves_high frequency h

/-- At or above the crossing threshold, low mode switches high. -/
theorem seb_crossing_switches_low_to_high
    (frequency : ℚ)
    (h : channelCrossing ≤ frequency) :
    nextMode .low frequency = .high := by
  simp [nextMode, h]

/-- At or below the release threshold, high mode switches low. -/
theorem seb_release_switches_high_to_low
    (frequency : ℚ)
    (h : frequency ≤ releaseThreshold) :
    nextMode .high frequency = .low := by
  simp [nextMode, h]

/-- The deadband has exactly the configured width. -/
theorem seb_deadband_width :
    channelCrossing - releaseThreshold = (1 : ℚ) / 20 := by
  exact hysteresis_gap_exact

/-- The deadband is nonempty and has a rational midpoint. -/
theorem seb_deadband_nonempty :
    ∃ frequency : ℚ, InHysteresisBand frequency := by
  refine ⟨(releaseThreshold + channelCrossing) / 2, ?_, ?_⟩
  · have h := release_below_crossing
    linarith
  · have h := release_below_crossing
    linarith

end Entry11
end Bitcoin
end M311
