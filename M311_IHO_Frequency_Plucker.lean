import M311_SAT_IHO_Cayley

/-! Exact rational IHO frequency band and Gr(2,4) Plücker bridge. -/

namespace M311
namespace Geometry

structure PluckerRat where
  p12 : ℚ
  p13 : ℚ
  p14 : ℚ
  p23 : ℚ
  p24 : ℚ
  p34 : ℚ
  deriving DecidableEq, Repr

def KleinRelationRat (p : PluckerRat) : Prop :=
  p.p12 * p.p34 - p.p13 * p.p24 + p.p14 * p.p23 = 0

instance (p : PluckerRat) : Decidable (KleinRelationRat p) := by
  unfold KleinRelationRat
  infer_instance

/-- Coordinates of the decomposable bivector u ∧ v. -/
def PluckerRat.ofVectors (u v : Fin 4 → ℚ) : PluckerRat :=
  ⟨u 0 * v 1 - u 1 * v 0,
   u 0 * v 2 - u 2 * v 0,
   u 0 * v 3 - u 3 * v 0,
   u 1 * v 2 - u 2 * v 1,
   u 1 * v 3 - u 3 * v 1,
   u 2 * v 3 - u 3 * v 2⟩

theorem wedge_coordinates_satisfy_klein (u v : Fin 4 → ℚ) :
    KleinRelationRat (PluckerRat.ofVectors u v) := by
  simp [KleinRelationRat, PluckerRat.ofVectors]
  ring

def scalePlucker (c : ℚ) (p : PluckerRat) : PluckerRat :=
  ⟨c*p.p12, c*p.p13, c*p.p14, c*p.p23, c*p.p24, c*p.p34⟩

theorem kleinRat_scale (c : ℚ) (p : PluckerRat)
    (h : KleinRelationRat p) : KleinRelationRat (scalePlucker c p) := by
  unfold KleinRelationRat scalePlucker at *
  calc
    (c*p.p12)*(c*p.p34) - (c*p.p13)*(c*p.p24) + (c*p.p14)*(c*p.p23)
      = c*c*(p.p12*p.p34 - p.p13*p.p24 + p.p14*p.p23) := by ring
    _ = 0 := by rw [h]; ring

/-- Exact Plücker band endpoints 4.2 and 4.5. -/
def pluckerBandLower : ℚ := 21 / 5
def pluckerBandUpper : ℚ := 9 / 2
def InPluckerBand (x : ℚ) : Prop :=
  pluckerBandLower ≤ x ∧ x ≤ pluckerBandUpper

theorem plucker_band_ordered : pluckerBandLower < pluckerBandUpper := by
  norm_num [pluckerBandLower, pluckerBandUpper]

theorem plucker_band_width : pluckerBandUpper - pluckerBandLower = 3 / 10 := by
  norm_num [pluckerBandLower, pluckerBandUpper]

end Geometry

namespace Complexity
namespace Rotor

/-- Exact rational IHO frequency band [4.2, 4.5]. -/
def ihoFrequencyLower : ℚ := 21 / 5
def ihoFrequencyUpper : ℚ := 9 / 2
def IHOFrequencyInBand (omega : ℚ) : Prop :=
  ihoFrequencyLower ≤ omega ∧ omega ≤ ihoFrequencyUpper

theorem iho_frequency_band_ordered : ihoFrequencyLower < ihoFrequencyUpper := by
  norm_num [ihoFrequencyLower, ihoFrequencyUpper]

theorem iho_frequency_band_width :
    ihoFrequencyUpper - ihoFrequencyLower = 3 / 10 := by
  norm_num [ihoFrequencyLower, ihoFrequencyUpper]

structure BandedIHOFrequency where
  base : IHOFrequency
  inBand : IHOFrequencyInBand base.omega

/-- Typed joint state; this does not assert reachability or polynomial time. -/
structure IHOPluckerState where
  frequency : BandedIHOFrequency
  plucker : M311.Geometry.PluckerRat
  pluckerOnKlein : M311.Geometry.KleinRelationRat plucker
  bandCoordinate : ℚ
  bandCoordinateAdmissible : M311.Geometry.InPluckerBand bandCoordinate

theorem joint_state_has_banded_frequency (s : IHOPluckerState) :
    IHOFrequencyInBand s.frequency.base.omega := s.frequency.inBand

theorem joint_state_has_klein_point (s : IHOPluckerState) :
    M311.Geometry.KleinRelationRat s.plucker := s.pluckerOnKlein

theorem joint_state_band_coordinate_admissible (s : IHOPluckerState) :
    M311.Geometry.InPluckerBand s.bandCoordinate := s.bandCoordinateAdmissible

end Rotor
end Complexity
end M311
