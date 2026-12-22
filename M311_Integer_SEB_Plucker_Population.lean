import M311_Frequency_Plucker_Encoding
import M311_SAT_Population_Bridge

/-!
# Integer SEB transition and Pluecker-coupled population

The transition is a deterministic controller tick on the 10,000-scale
integer encoding. It holds the measured frequency and IHO sample fixed for
one tick, updates the hysteretic mode, and increments the cycle counter.
This gives a genuine strict cycle-progress theorem for this strengthened
operational transition; it does not claim the original relational SEB
contract itself excludes stationary states.

The population transition applies the independent SAT witness filter while
carrying the six-slot Pluecker code unchanged. Klein-quadric preservation
therefore follows by invariant transport, not by assuming every arbitrary
six-tuple is decomposable.
-/

namespace M311
namespace Encoding

open M311.Bitcoin.Entry11
open M311.Geometry

/-- Integer Channel 37 crossing test on the exact 10,000 scale. -/
def integerModeUpdate (mode : FrequencyMode) (frequencyTick : ℤ) :
    FrequencyMode :=
  match mode with
  | .low => if 5888000 ≤ frequencyTick then .high else .low
  | .high => if frequencyTick ≤ 5887500 then .low else .high

/-- A deterministic SEB controller tick: preserve measurements, update mode,
and advance the cycle exactly once. -/
def integerSEBStep (c : FrequencyIHOCode) : FrequencyIHOCode :=
  { frequencyTick := c.frequencyTick
    mode := integerModeUpdate c.mode c.frequencyTick
    cycle := c.cycle + 1
    ihoTick := c.ihoTick }

/-- The decoded frequency is above the Channel 37 crossing exactly when its
integer tick is at least 5,888,000. -/
theorem crossing_iff_integer_tick (t : ℤ) :
    channelCrossing ≤ (t : ℚ) / 10000 ↔ 5888000 ≤ t := by
  constructor
  · intro h
    have hmul := mul_le_mul_of_nonneg_right h
      (by norm_num : (0 : ℚ) ≤ 10000)
    norm_num [channelCrossing] at hmul
    exact_mod_cast hmul
  · intro h
    have hq : (5888000 : ℚ) ≤ (t : ℚ) := by exact_mod_cast h
    have hdiv := div_le_div_of_nonneg_right hq
      (by norm_num : (0 : ℚ) ≤ 10000)
    norm_num [channelCrossing] at hdiv ⊢
    exact hdiv

/-- The decoded frequency is strictly below the release boundary exactly when its
integer tick is less than 5,887,500. -/
theorem release_iff_integer_tick (t : ℤ) :
    (t : ℚ) / 10000 < releaseThreshold ↔ t < 5887500 := by
  constructor
  · intro h
    have hmul := mul_lt_mul_of_pos_right h
      (by norm_num : (0 : ℚ) < 10000)
    norm_num [releaseThreshold, channelCrossing, hysteresis] at hmul
    exact_mod_cast hmul
  · intro h
    have hq : (t : ℚ) < (5887500 : ℚ) := by exact_mod_cast h
    have hdiv := div_lt_div_of_pos_right hq
      (by norm_num : (0 : ℚ) < 10000)
    norm_num [releaseThreshold, channelCrossing, hysteresis] at hdiv ⊢
    exact hdiv

/-- The inclusive release boundary is exactly 5,887,500 integer ticks. -/
theorem release_le_iff_integer_tick (t : ℤ) :
    (t : ℚ) / 10000 ≤ releaseThreshold ↔ t ≤ 5887500 := by
  constructor
  · intro h
    have hmul := mul_le_mul_of_nonneg_right h
      (by norm_num : (0 : ℚ) ≤ 10000)
    norm_num [releaseThreshold, channelCrossing, hysteresis] at hmul
    exact_mod_cast hmul
  · intro h
    have hq : (t : ℚ) ≤ (5887500 : ℚ) := by exact_mod_cast h
    have hdiv := div_le_div_of_nonneg_right hq
      (by norm_num : (0 : ℚ) ≤ 10000)
    norm_num [releaseThreshold, channelCrossing, hysteresis] at hdiv ⊢
    exact hdiv

/-- Integer mode selection agrees exactly with the rational hysteresis rule. -/
theorem integerModeUpdate_matches_rational
    (mode : FrequencyMode) (t : ℤ) :
    integerModeUpdate mode t =
      nextMode mode ((t : ℚ) / 10000) := by
  cases mode
  · simp [integerModeUpdate, nextMode, crossing_iff_integer_tick]
  · simp [integerModeUpdate, nextMode, release_le_iff_integer_tick]

/-- One integer tick decodes to a valid SEB transition whenever the input
integer state satisfies the calibrated integer bounds. -/
theorem decode_integerSEBStep_is_SEBTransition
    (c : FrequencyIHOCode)
    (h : FrequencyIHOCodeAdmissible c) :
    SEBTransition (decodeFrequencyIHO c)
      (decodeFrequencyIHO (integerSEBStep c)) := by
  rcases h with ⟨hf, hiLo, hiHi⟩
  constructor
  · simp [integerSEBStep, decodeFrequencyIHO]
  · constructor
    · constructor
      · change (72 : ℚ) / 5 ≤ (c.frequencyTick : ℚ) / 10000
        have hfq : (144000 : ℚ) ≤ (c.frequencyTick : ℚ) := by
          exact_mod_cast hf
        nlinarith
      · rfl
    · constructor
      · simp [integerSEBStep, decodeFrequencyIHO, fixedPointScale,
          integerModeUpdate_matches_rational]
      · constructor
        · change (21 : ℚ) / 5 ≤ (c.ihoTick : ℚ) / 10000
          have hiq : (42000 : ℚ) ≤ (c.ihoTick : ℚ) := by
            exact_mod_cast hiLo
          nlinarith
        · change (c.ihoTick : ℚ) / 10000 ≤ (9 : ℚ) / 2
          have hiq : (c.ihoTick : ℚ) ≤ (45000 : ℚ) := by
            exact_mod_cast hiHi
          nlinarith

/-- The integer controller tick always advances its cycle strictly. -/
theorem integerSEBStep_strict_cycle (c : FrequencyIHOCode) :
    c.cycle < (integerSEBStep c).cycle := by
  simp [integerSEBStep]

/-- A strict cycle increment rules out a stationary integer controller tick. -/
theorem integerSEBStep_not_stationary (c : FrequencyIHOCode) :
    integerSEBStep c ≠ c := by
  intro h
  have hc := congrArg FrequencyIHOCode.cycle h
  have hlt := integerSEBStep_strict_cycle c
  rw [hc] at hlt
  exact Nat.lt_irrefl _ hlt

/-- The fixed-point multiplier is determined exactly by the updated mode. -/
def multiplierTick (mode : FrequencyMode) : ℤ :=
  match mode with
  | .low => 320000
  | .high => 335000

theorem multiplierTick_exact (mode : FrequencyMode) :
    (multiplierTick mode : ℚ) / 10000 = modeMultiplier mode := by
  cases mode <;> norm_num [multiplierTick, modeMultiplier,
    multiplierLow, multiplierHigh]

end Encoding

namespace Complexity
namespace SAT

open M311.Encoding
open M311.Geometry

/-- A SAT population state carrying a fixed-point SEB state and six Pluecker
coordinates over the M-311 residue ring. -/
structure PluckerCoupledPopulationState (n : ℕ) where
  candidates : Finset (Assignment n)
  frequency : FrequencyIHOCode
  plucker : PluckerCode M311Residue
  deriving DecidableEq

/-- The Pluecker payload satisfies the serialized Klein equation. -/
def HasKleinInvariant {n : ℕ}
    (s : PluckerCoupledPopulationState n) : Prop :=
  PluckerCodeKlein s.plucker

/-- One coupled step: verifier selection, integer SEB tick, and invariant
Pluecker payload transport. -/
def pluckerCoupledStep {n : ℕ} (f : CNF n)
    (s : PluckerCoupledPopulationState n) :
    PluckerCoupledPopulationState n :=
  { candidates := s.candidates.filter (fun a => checkWitness f a)
    frequency := integerSEBStep s.frequency
    plucker := s.plucker }

/-- The coupled step preserves the serialized Klein invariant exactly. -/
theorem pluckerCoupledStep_preserves_klein {n : ℕ}
    (f : CNF n) (s : PluckerCoupledPopulationState n)
    (hKlein : HasKleinInvariant s) :
    HasKleinInvariant (pluckerCoupledStep f s) := by
  exact hKlein

/-- The coupled step preserves existence of an independently verified SAT
witness in the candidate population. -/
theorem pluckerCoupledStep_preserves_witness {n : ℕ}
    (f : CNF n) (s : PluckerCoupledPopulationState n)
    (hSat : ∃ a ∈ s.candidates, checkWitness f a = true) :
    ∃ a ∈ (pluckerCoupledStep f s).candidates,
      checkWitness f a = true := by
  rcases hSat with ⟨a, ha, hcheck⟩
  refine ⟨a, ?_, hcheck⟩
  simp [pluckerCoupledStep, hcheck, ha]

/-- The candidate population never gains an unverified assignment. -/
theorem pluckerCoupledStep_members_verified {n : ℕ}
    (f : CNF n) (s : PluckerCoupledPopulationState n)
    (a : Assignment n)
    (ha : a ∈ (pluckerCoupledStep f s).candidates) :
    a ∈ s.candidates ∧ checkWitness f a = true := by
  simpa [pluckerCoupledStep] using ha

/-- The coupled controller component has strict cycle progress. -/
theorem pluckerCoupledStep_cycle_progress {n : ℕ}
    (f : CNF n) (s : PluckerCoupledPopulationState n) :
    s.frequency.cycle <
      (pluckerCoupledStep f s).frequency.cycle := by
  exact integerSEBStep_strict_cycle s.frequency

end SAT
end Complexity
end M311
