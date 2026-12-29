import M311_Egan_Minkowski_Foundation
import M311_Plucker_Klein

namespace M311
namespace Population

open M311.Core
open M311.Geometry

/-!
A source-backed interface between the currently recovered spectral state and
Gr(2,4) population features.

The eight-bit map below is a ranking feature projection only. It is NOT the
SAT encoding, does not discard or alter the CNF witness, and is not claimed to
recover the historical PHG/IHO spectral operator. The original operator and
its Boolean-to-manifold encoder remain separate source-recovery obligations.
-/

/-- First four Boolean feature bits as a vector in Z^4. -/
def firstBooleanVector (bits : Fin 8 → Bool) : Fin 4 → ℤ :=
  fun i => if bits ⟨i.val, by omega⟩ then 1 else 0

/-- Last four Boolean feature bits as a vector in Z^4. -/
def secondBooleanVector (bits : Fin 8 → Bool) : Fin 4 → ℤ :=
  fun i => if bits ⟨i.val + 4, by omega⟩ then 1 else 0

/-- Decomposable Gr(2,4) feature projection of eight Boolean coordinates. -/
def booleanPluckerProjection (bits : Fin 8 → Bool) : PluckerCoordinates :=
  pluckerCoordinates (firstBooleanVector bits) (secondBooleanVector bits)

theorem boolean_projection_is_on_klein (bits : Fin 8 → Bool) :
    KleinRelation (booleanPluckerProjection bits) := by
  exact decomposable_coordinates_obey_klein
    (firstBooleanVector bits) (secondBooleanVector bits)

/-- L1 mass of the six exact Plücker coefficients. -/
def pluckerCoefficientMass (p : PluckerCoordinates) : ℚ :=
  |(p.p12 : ℚ)| + |(p.p13 : ℚ)| + |(p.p14 : ℚ)| +
  |(p.p23 : ℚ)| + |(p.p24 : ℚ)| + |(p.p34 : ℚ)|

/-- L1 participation of the recovered four-coordinate eigenvector. -/
def eigenvectorParticipation (s : SpectralState) : ℚ :=
  Finset.univ.sum fun i : Fin 4 => |s.eigenvector i|

/--
Exact-rational participation score.

It couples the recovered eigenvalue/eigenspace/eigenvector data to the
six Plücker coefficients. A state off the Klein quadric receives zero.
This is a formally specified ranking functional, not a claim that the
missing historical spectral operator has been reconstructed.
-/
def spectralParticipationScore (s : SpectralState)
    (p : PluckerCoordinates) : ℚ :=
  if KleinRelation p then
    |s.eigenvalue| * (s.eigenspace_dimension : ℚ) *
      (1 + eigenvectorParticipation s) *
      (1 + pluckerCoefficientMass p)
  else 0

theorem spectral_participation_nonnegative
    (s : SpectralState) (p : PluckerCoordinates) :
    0 ≤ spectralParticipationScore s p := by
  unfold spectralParticipationScore
  by_cases h : KleinRelation p
  · simp [h]
    positivity
  · simp [h]

theorem boolean_projection_has_participation
    (s : SpectralState) (bits : Fin 8 → Bool) :
    spectralParticipationScore s (booleanPluckerProjection bits) =
      |s.eigenvalue| * (s.eigenspace_dimension : ℚ) *
        (1 + eigenvectorParticipation s) *
        (1 + pluckerCoefficientMass (booleanPluckerProjection bits)) := by
  simp [spectralParticipationScore, boolean_projection_is_on_klein]

/-- Ranking is the ordinary exact rational order on participation scores. -/
def SpectrallyDominates
    (s : SpectralState) (p q : PluckerCoordinates) : Prop :=
  spectralParticipationScore s q ≤ spectralParticipationScore s p

theorem spectral_dominance_transitive
    (s : SpectralState) (p q r : PluckerCoordinates)
    (hpq : SpectrallyDominates s p q)
    (hqr : SpectrallyDominates s q r) :
    SpectrallyDominates s p r :=
  le_trans hpq hqr

theorem klein_scale_preserves_population_score
    (s : SpectralState) (c : ℤ) (p : PluckerCoordinates)
    (h : KleinRelation p) :
    spectralParticipationScore s (scale c p) =
      |s.eigenvalue| * (s.eigenspace_dimension : ℚ) *
        (1 + eigenvectorParticipation s) *
        (1 + pluckerCoefficientMass (scale c p)) := by
  have hscale : KleinRelation (scale c p) := klein_relation_scale c p h
  simp [spectralParticipationScore, hscale]

end Population
end M311
