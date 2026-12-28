import Mathlib
import M311_Bitcoin_Entry11_Frequency_IHO_SEB

namespace Telemetry.V7.Channel37

abbrev channelStart : ℚ := M311.Bitcoin.Entry11.channelStart
abbrev channelCrossing : ℚ := M311.Bitcoin.Entry11.channelCrossing
abbrev multiplierLow : ℚ := M311.Bitcoin.Entry11.multiplierLow
abbrev multiplierHigh : ℚ := M311.Bitcoin.Entry11.multiplierHigh
abbrev hysteresis : ℚ := M311.Bitcoin.Entry11.hysteresis

structure RotorTelemetry where
  nonce : UInt32
  ihoX : ℚ
  ihoY : ℚ
  sebScale : ℚ
  channel37 : UInt32
  deriving DecidableEq, Repr

/-- Channel 37 is extracted from an already-produced telemetry record. -/
def extractChannel37 (t : RotorTelemetry) : UInt32 := t.channel37

/-- Updating the channel coordinate leaves the nonce and other telemetry intact. -/
def setChannel37 (t : RotorTelemetry) (c : UInt32) : RotorTelemetry :=
  { t with channel37 := c }

theorem channel_ratio_exact :
    channelCrossing / channelStart = 368 / 9 := by
  norm_num [channelCrossing, channelStart]

theorem channel37_det (t₁ t₂ : RotorTelemetry) (h : t₁ = t₂) :
    extractChannel37 t₁ = extractChannel37 t₂ := by
  cases h
  rfl

theorem channel37_preserves_nonce (t : RotorTelemetry) (c : UInt32) :
    (setChannel37 t c).nonce = t.nonce := by
  rfl

theorem channel37_preserves_ihoX (t : RotorTelemetry) (c : UInt32) :
    (setChannel37 t c).ihoX = t.ihoX := by
  rfl

theorem channel37_preserves_ihoY (t : RotorTelemetry) (c : UInt32) :
    (setChannel37 t c).ihoY = t.ihoY := by
  rfl

theorem channel37_preserves_sebScale (t : RotorTelemetry) (c : UInt32) :
    (setChannel37 t c).sebScale = t.sebScale := by
  rfl

theorem calibration_constants_reused :
    channelStart = 72 / 5 ∧
    channelCrossing = 2944 / 5 ∧
    multiplierLow = 32 ∧
    multiplierHigh = 67 / 2 ∧
    hysteresis = 1 / 20 := by
  exact M311.Bitcoin.Entry11.calibration_constants_exact

#print axioms channel_ratio_exact
#print axioms channel37_det
#print axioms channel37_preserves_nonce
#print axioms channel37_preserves_ihoX
#print axioms channel37_preserves_ihoY
#print axioms channel37_preserves_sebScale
#print axioms calibration_constants_reused

end Telemetry.V7.Channel37
