import Mathlib
import M311_Bitcoin_Entry11_Frequency_IHO_SEB
import Telemetry.V7.Permutation

namespace Telemetry.V7.Channel37

abbrev channelStart : ℚ := M311.Bitcoin.Entry11.channelStart
abbrev channelCrossing : ℚ := M311.Bitcoin.Entry11.channelCrossing
abbrev multiplierLow : ℚ := M311.Bitcoin.Entry11.multiplierLow
abbrev multiplierHigh : ℚ := M311.Bitcoin.Entry11.multiplierHigh
abbrev hysteresis : ℚ := M311.Bitcoin.Entry11.hysteresis

/-! The source's IHO q-coordinate uses the full UInt32 range as its
    denominator. It is a telemetry coordinate ending at 1163.2; this is
    distinct from the SEB mode-switch threshold 588.8 below. -/

def nonceMaxQ : ℚ := 4294967295
def ihoUpper : ℚ := 5816 / 5
def ihoSpan : ℚ := 5744 / 5
def entropyScale : ℚ := 1787 / 2000

/-- Exact rational form of 14.4 + (nonce / 0xFFFFFFFF) * (1163.2 - 14.4). -/
def ihoCoordinate (nonce : UInt32) : ℚ :=
  channelStart + ((nonce.toNat : ℚ) / nonceMaxQ) * ihoSpan

/-- Apply the recovered UInt32 permutation before the rational IHO mapping. -/
def mappedIhoCoordinate (workerId nonce : UInt32) : ℚ :=
  ihoCoordinate (Telemetry.V7.Permutation.perm workerId nonce)

theorem iho_span_exact :
    ihoSpan = ihoUpper - channelStart := by
  norm_num [ihoSpan, ihoUpper, channelStart,
    M311.Bitcoin.Entry11.channelStart]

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

theorem iho_endpoints_exact :
    channelStart = 72 / 5 ∧ ihoUpper = 5816 / 5 ∧
    ihoSpan = 5744 / 5 ∧ entropyScale = 1787 / 2000 := by
  norm_num [channelStart, ihoUpper, ihoSpan, entropyScale,
    M311.Bitcoin.Entry11.channelStart]

theorem ihoCoordinate_zero :
    ihoCoordinate (0 : UInt32) = channelStart := by
  simp [ihoCoordinate]

theorem ihoCoordinate_max :
    ihoCoordinate (UInt32.ofNat 4294967295) = ihoUpper := by
  norm_num [ihoCoordinate, nonceMaxQ, ihoUpper, ihoSpan,
    channelStart, M311.Bitcoin.Entry11.channelStart]

theorem mappedIhoCoordinate_deterministic (workerId nonce : UInt32) :
    mappedIhoCoordinate workerId nonce =
      ihoCoordinate (Telemetry.V7.Permutation.perm workerId nonce) := by
  rfl

theorem channel_ratio_exact :
    channelCrossing / channelStart = 368 / 9 := by
  change M311.Bitcoin.Entry11.channelCrossing /
      M311.Bitcoin.Entry11.channelStart = 368 / 9
  rcases M311.Bitcoin.Entry11.calibration_constants_exact with
    ⟨hstart, hcross, _, _, _⟩
  rw [hcross, hstart]
  norm_num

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

#print axioms iho_span_exact
#print axioms iho_endpoints_exact
#print axioms ihoCoordinate_zero
#print axioms ihoCoordinate_max
#print axioms mappedIhoCoordinate_deterministic
#print axioms channel_ratio_exact
#print axioms channel37_det
#print axioms channel37_preserves_nonce
#print axioms channel37_preserves_ihoX
#print axioms channel37_preserves_ihoY
#print axioms channel37_preserves_sebScale
#print axioms calibration_constants_reused

end Telemetry.V7.Channel37
