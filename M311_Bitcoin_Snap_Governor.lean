import Mathlib
import M311_Bitcoin_Entry11_Frequency_IHO_SEB

/-!
Ashlynn NSIS / M-311 Bitcoin step-64 snap governor.

The snap is a deterministic cyclic ordering of the full uint32 nonce domain.
Its geometric/controller state never replaces SHA-256d or the target predicate.
-/

namespace M311
namespace Bitcoin
namespace SnapGovernor

open Entry11

/-- Three most recent distinct block-template tips retained by the runtime governor. -/
def threeBlockGovernorCapacity : Nat := 3

/-- Macro-Snap progression immediately before the manifold answer. -/
def macroSnapCycles : List Nat := [59, 60, 61, 62, 63]

/-- The user's exact manifold snap answer step. -/
def snapAnswerStep : Nat := 64

/-- Exact Channel 37 controller transition coordinate. -/
def snapFrequency : ℚ := Entry11.channelCrossing

/-- The step-64 controller state reached from the low-frequency mode. -/
def snapMode : Entry11.FrequencyMode :=
  Entry11.nextMode .low snapFrequency

/-- Calibrated multiplier selected by the snap mode. -/
def snapMultiplier : ℚ := Entry11.modeMultiplier snapMode

/-- Newton/Lorentz rotor plane from the supplied M-311 guide. -/
def snapRotorPlane : Nat × Nat := (0, 3)

/-- Rotor angle expressed as an exact multiple of π. -/
def snapRotorAnglePiFraction : ℚ :=
  (snapMultiplier - Entry11.multiplierLow) /
    (Entry11.multiplierHigh - Entry11.multiplierLow)

/-- Exact rational release threshold for the SEB hysteresis controller. -/
def snapReleaseThreshold : ℚ := Entry11.releaseThreshold

/-- Exact reference entropy ratio; this is an architecture condition, not PoW. -/
def snapHTopo : ℚ := Entry11.ihoReference

/-- Plücker coordinate band retained by the M-311 framework. -/
def pluckerBandLower : ℚ := 21 / 5
def pluckerBandUpper : ℚ := 9 / 2

/-- The 5e8 value remains a transition marker, not a search roof. -/
def sebSecondaryTransition : Nat := 500000000

/-- The guide's 1163 reference is telemetry only, not a nonce or hash target. -/
def snapTelemetryReference : ℚ := 1163

/-- uint32 nonce space represented as a cyclic additive group. -/
abbrev NonceRing := ZMod (2 ^ 32)

/-- Step-64 snap ordering: rotate the complete nonce ring by a fixed origin. -/
def snapNonce (origin offset : NonceRing) : NonceRing := origin + offset

theorem three_block_governor_capacity_exact :
    threeBlockGovernorCapacity = 3 := rfl

theorem macro_snap_cycles_exact :
    macroSnapCycles = [59, 60, 61, 62, 63] := rfl

theorem snap_answer_step_exact :
    snapAnswerStep = 64 := rfl

theorem snap_frequency_exact :
    snapFrequency = (2944 : ℚ) / 5 := rfl

theorem snap_mode_is_high :
    snapMode = Entry11.FrequencyMode.high := by
  exact Entry11.seb_crossing_point_engages

theorem snap_multiplier_exact :
    snapMultiplier = (67 : ℚ) / 2 := by
  rw [snapMultiplier, snap_mode_is_high]
  exact Entry11.multiplier_high_exact

theorem snap_rotor_plane_exact :
    snapRotorPlane = (0, 3) := rfl

theorem snap_rotor_angle_is_pi :
    snapRotorAnglePiFraction = 1 := by
  rw [snapRotorAnglePiFraction, snapMultiplier_exact]
  norm_num [Entry11.multiplierLow, Entry11.multiplierHigh]

theorem snap_release_threshold_exact :
    snapReleaseThreshold = (11775 : ℚ) / 20 :=
  Entry11.release_threshold_exact

theorem snap_entropy_reference_exact :
    snapHTopo = (1787 : ℚ) / 2000 :=
  Entry11.iho_reference_exact

theorem plucker_band_exact :
    pluckerBandLower = (21 : ℚ) / 5 ∧
      pluckerBandUpper = (9 : ℚ) / 2 := by
  constructor <;> rfl

theorem secondary_transition_is_exact :
    sebSecondaryTransition = 500000000 := rfl

theorem telemetry_reference_is_exact :
    snapTelemetryReference = 1163 := rfl

/--
The step-64 snap is a bijection on the entire uint32 nonce ring. It changes
ordering only: it cannot omit a nonce or duplicate one.
-/
theorem snap_nonce_bijective (origin : NonceRing) :
    Function.Bijective (snapNonce origin) := by
  constructor
  · intro a b h
    exact add_left_cancel h
  · intro y
    refine ⟨y - origin, ?_⟩
    simp [snapNonce]

/-- The snap does not replace the independent SHA-256d target condition. -/
theorem consensus_still_requires_hash_check
    {hashAsInteger : Entry11.Header → ℕ}
    {target : Entry11.Target}
    {candidate : Entry11.Candidate}
    (h : Entry11.ConsensusCandidate hashAsInteger target candidate) :
    Entry11.SHA256dMeetsTarget hashAsInteger target candidate.header :=
  Entry11.consensus_requires_independent_hash_check h

end SnapGovernor
end Bitcoin
end M311
