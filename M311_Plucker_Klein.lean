import Mathlib

namespace M311
namespace Geometry

/-!
Concrete six-coordinate Plücker representation for Gr(2,4).
Coordinates are stored explicitly, and the Klein-quadric relation is a
machine-checkable predicate. This is an algebraic representation; an
application-specific encoder from protein/mining data remains a separate
obligation.
-/

structure PluckerCoordinates where
  p12 : ℤ
  p13 : ℤ
  p14 : ℤ
  p23 : ℤ
  p24 : ℤ
  p34 : ℤ
  deriving DecidableEq, Repr

/-- The Plücker relation defining the Klein quadric in P⁵. -/
def KleinRelation (p : PluckerCoordinates) : Prop :=
  p.p12 * p.p34 - p.p13 * p.p24 + p.p14 * p.p23 = 0

instance (p : PluckerCoordinates) : Decidable (KleinRelation p) := by
  unfold KleinRelation
  infer_instance

/-- Coordinates of the decomposable bivector formed by two vectors in ℤ⁴. -/
def pluckerCoordinates (u v : Fin 4 → ℤ) : PluckerCoordinates where
  p12 := u 0 * v 1 - u 1 * v 0
  p13 := u 0 * v 2 - u 2 * v 0
  p14 := u 0 * v 3 - u 3 * v 0
  p23 := u 1 * v 2 - u 2 * v 1
  p24 := u 1 * v 3 - u 3 * v 1
  p34 := u 2 * v 3 - u 3 * v 2

/-- Every decomposable bivector's coordinates satisfy the Klein relation. -/
theorem decomposable_coordinates_obey_klein
    (u v : Fin 4 → ℤ) :
    KleinRelation (pluckerCoordinates u v) := by
  simp only [KleinRelation, pluckerCoordinates]
  ring

/-- Scaling all six Plücker coordinates preserves the Klein relation. -/
def scale (c : ℤ) (p : PluckerCoordinates) : PluckerCoordinates :=
  ⟨c*p.p12, c*p.p13, c*p.p14, c*p.p23, c*p.p24, c*p.p34⟩

theorem klein_relation_scale
    (c : ℤ) (p : PluckerCoordinates)
    (h : KleinRelation p) :
    KleinRelation (scale c p) := by
  unfold KleinRelation scale at *
  calc
    (c * p.p12) * (c * p.p34) -
        (c * p.p13) * (c * p.p24) +
        (c * p.p14) * (c * p.p23)
      = c * c * (p.p12 * p.p34 - p.p13 * p.p24 + p.p14 * p.p23) := by ring
    _ = 0 := by rw [h]; ring

/-- The zero bivector is on the affine Klein cone. -/
theorem zero_on_klein :
    KleinRelation ⟨0, 0, 0, 0, 0, 0⟩ := by
  simp [KleinRelation]

/-- A simple decomposable bivector e₁₂ is on the Klein cone. -/
theorem basis12_on_klein :
    KleinRelation ⟨1, 0, 0, 0, 0, 0⟩ := by
  simp [KleinRelation]

end Geometry
end M311
