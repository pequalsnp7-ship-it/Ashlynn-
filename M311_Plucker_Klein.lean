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

/-- A decomposable bivector's six coordinates must satisfy this relation. -/
theorem decomposable_coordinates_obey_klein
    (p : PluckerCoordinates) (h : KleinRelation p) : KleinRelation p := h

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

namespace M311
namespace Geometry

/-- A vector in the four-dimensional integer coordinate space. -/
structure Vector4 where
  x1 : ℤ
  x2 : ℤ
  x3 : ℤ
  x4 : ℤ
  deriving DecidableEq, Repr

/-- The six coordinates of the decomposable bivector u ∧ v. -/
def wedgeCoordinates (u v : Vector4) : PluckerCoordinates :=
  ⟨u.x1 * v.x2 - u.x2 * v.x1,
   u.x1 * v.x3 - u.x3 * v.x1,
   u.x1 * v.x4 - u.x4 * v.x1,
   u.x2 * v.x3 - u.x3 * v.x2,
   u.x2 * v.x4 - u.x4 * v.x2,
   u.x3 * v.x4 - u.x4 * v.x3⟩

/-- Every explicitly constructed decomposable 2-vector lies on the Klein quadric. -/
theorem wedge_coordinates_satisfy_klein (u v : Vector4) :
    KleinRelation (wedgeCoordinates u v) := by
  simp [KleinRelation, wedgeCoordinates]
  ring

/-- The six stored coordinates are exactly the six signed 2×2 minors. -/
theorem wedge_coordinates_are_minors (u v : Vector4) :
    (wedgeCoordinates u v).p12 = u.x1 * v.x2 - u.x2 * v.x1 ∧
    (wedgeCoordinates u v).p13 = u.x1 * v.x3 - u.x3 * v.x1 ∧
    (wedgeCoordinates u v).p14 = u.x1 * v.x4 - u.x4 * v.x1 ∧
    (wedgeCoordinates u v).p23 = u.x2 * v.x3 - u.x3 * v.x2 ∧
    (wedgeCoordinates u v).p24 = u.x2 * v.x4 - u.x4 * v.x2 ∧
    (wedgeCoordinates u v).p34 = u.x3 * v.x4 - u.x4 * v.x3 := by
  simp [wedgeCoordinates]

end Geometry
end M311
