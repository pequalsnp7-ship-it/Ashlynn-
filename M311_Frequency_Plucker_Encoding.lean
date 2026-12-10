import M311_Bitcoin_Entry11_Frequency_IHO_SEB
import M311_Plucker_Klein

/-!
# Explicit, axiom-free project encodings

This module provides canonical integer fixed-point data for Channel 37/IHO
and a six-slot representation for Pluecker coordinates. Decoding is
constructive. Theorems are proved from the definitions; no project-specific
axioms, sorry placeholders, or admitted assumptions are introduced.

The fixed-point scale is 10,000, so every supplied calibration value is
represented exactly. This is an encoding contract, not a claim that the
controller dynamics have a progress guarantee.
-/

namespace M311
namespace Encoding

open M311.Bitcoin.Entry11
open M311.Geometry

/-- Exact fixed-point scale: one integer tick is 1/10,000. -/
def fixedPointScale : ℚ := 10000

/--
Integer representation of the Channel 37/IHO controller state.
Frequency and IHO are stored in 1/10,000 units. The multiplier is derived
from the mode rather than duplicated in storage.
-/
structure FrequencyIHOCode where
  frequencyTick : ℤ
  mode : FrequencyMode
  cycle : ℕ
  ihoTick : ℤ
  deriving DecidableEq, Repr

/-- Decode the fixed-point representation into the rational controller state. -/
def decodeFrequencyIHO (c : FrequencyIHOCode) : FrequencyState where
  frequency := (c.frequencyTick : ℚ) / fixedPointScale
  mode := c.mode
  multiplier := modeMultiplier c.mode
  cycle := c.cycle
  ihoIndex := (c.ihoTick : ℚ) / fixedPointScale

/-- Integer inequalities defining the calibrated Channel 37/IHO region. -/
def FrequencyIHOCodeAdmissible (c : FrequencyIHOCode) : Prop :=
  144000 ≤ c.frequencyTick ∧
  42000 ≤ c.ihoTick ∧ c.ihoTick ≤ 45000

/-- The exact fixed-point code decodes to an admissible rational state. -/
theorem decodeFrequencyIHO_admissible
    (c : FrequencyIHOCode)
    (h : FrequencyIHOCodeAdmissible c) :
    EntryAdmissible (decodeFrequencyIHO c) := by
  rcases h with ⟨hf, hiLo, hiHi⟩
  constructor
  · constructor
    · change (72 : ℚ) / 5 ≤ (c.frequencyTick : ℚ) / 10000
      have hfq : (144000 : ℚ) ≤ (c.frequencyTick : ℚ) := by
        exact_mod_cast hf
      nlinarith
    · rfl
  · constructor
    · change (21 : ℚ) / 5 ≤ (c.ihoTick : ℚ) / 10000
      have hiq : (42000 : ℚ) ≤ (c.ihoTick : ℚ) := by
        exact_mod_cast hiLo
      nlinarith
    · change (c.ihoTick : ℚ) / 10000 ≤ (9 : ℚ) / 2
      have hiq : (c.ihoTick : ℚ) ≤ (45000 : ℚ) := by
        exact_mod_cast hiHi
      nlinarith

/-- The Channel 37 crossing is exactly 5,888,000 fixed-point ticks. -/
theorem channel37_crossing_ticks :
    fixedPointScale * channelCrossing = 5888000 := by
  norm_num [fixedPointScale, channelCrossing]

/-- The hysteresis release boundary is exactly 5,887,500 fixed-point ticks. -/
theorem channel37_release_ticks :
    fixedPointScale * releaseThreshold = 5887500 := by
  norm_num [fixedPointScale, releaseThreshold, channelCrossing, hysteresis]

/-- The IHO band endpoints are exact integer ticks at this scale. -/
theorem iho_band_ticks :
    fixedPointScale * ihoLower = 42000 ∧
    fixedPointScale * ihoUpper = 45000 := by
  norm_num [fixedPointScale, ihoLower, ihoUpper]

/-- The SEB low/high multipliers are exact fixed-point values. -/
theorem seb_multiplier_ticks :
    fixedPointScale * multiplierLow = 320000 ∧
    fixedPointScale * multiplierHigh = 335000 := by
  norm_num [fixedPointScale, multiplierLow, multiplierHigh]

/-- The 0.8935 IHO reference is represented exactly by tick 8935. -/
theorem iho_reference_ticks :
    fixedPointScale * ihoReference = 8935 := by
  norm_num [fixedPointScale, ihoReference]

/-! ## Pluecker six-slot serialization -/

/-- A canonical six-element slot vector, ordered 12,13,14,23,24,34. -/
abbrev PluckerCode (R : Type*) := Fin 6 → R

/-- Serialize the named Pluecker fields into their canonical six slots. -/
def packPlucker [CommRing R] (p : Plucker6 R) : PluckerCode R :=
  fun i =>
    match i.val with
    | 0 => p.p12
    | 1 => p.p13
    | 2 => p.p14
    | 3 => p.p23
    | 4 => p.p24
    | _ => p.p34

/-- Deserialize the canonical six slots into named Pluecker fields. -/
def unpackPlucker [CommRing R] (c : PluckerCode R) : Plucker6 R where
  p12 := c 0
  p13 := c 1
  p14 := c 2
  p23 := c 3
  p24 := c 4
  p34 := c 5

/-- Packing and then unpacking preserves every named coordinate. -/
theorem unpack_pack_plucker [CommRing R] (p : Plucker6 R) :
    unpackPlucker (packPlucker p) = p := by
  ext <;> simp [unpackPlucker, packPlucker]

/-- Unpacking and then packing preserves every one of the six slots. -/
theorem pack_unpack_plucker [CommRing R] (c : PluckerCode R) :
    packPlucker (unpackPlucker c) = c := by
  funext i
  fin_cases i <;> rfl

/-- Klein relation expressed directly over the six serialized slots. -/
def PluckerCodeKlein [CommRing R] (c : PluckerCode R) : Prop :=
  c 0 * c 5 - c 1 * c 4 + c 2 * c 3 = 0

/-- Serialization preserves the named-coordinate Klein predicate. -/
theorem pack_plucker_preserves_klein [CommRing R]
    (p : Plucker6 R) :
    PluckerCodeKlein (packPlucker p) ↔ KleinEquation p := by
  simp [PluckerCodeKlein, KleinEquation, packPlucker]

/-- A serialized wedge of two vectors always satisfies the Klein equation. -/
theorem packed_wedge_satisfies_klein [CommRing R]
    (u v : Vec4 R) :
    PluckerCodeKlein (packPlucker (pluckerEncode u v)) := by
  exact (pack_plucker_preserves_klein _).2 (pluckerEncode_klein u v)

/-- The same constructive serialization is available over the M-311 ring. -/
abbrev M311PluckerCode := PluckerCode M311Residue

theorem packed_m311_wedge_satisfies_klein
    (u v : Vec4 M311Residue) :
    PluckerCodeKlein (packPlucker (pluckerEncodeM311 u v)) :=
  packed_wedge_satisfies_klein u v

end Encoding
end M311
