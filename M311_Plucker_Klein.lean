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

/-- A canonical affine chart on the Klein quadric: when p12 = 1, the
remaining five coordinates reconstruct a decomposable bivector.  This
establishes the converse on this chart, not a global integral
decomposability theorem for arbitrary six-tuples. -/
theorem klein_unit_p12_iff_decomposable
    (p : PluckerCoordinates) (hp : p.p12 = 1) :
    KleinRelation p ↔
      ∃ u v : Fin 4 → ℤ, pluckerCoordinates u v = p := by
  constructor
  · intro hk
    cases p with
    | mk p12 p13 p14 p23 p24 p34 =>
      have hp12 : p12 = 1 := hp
      have hklein :
          p12 * p34 - p13 * p24 + p14 * p23 = 0 := hk
      refine ⟨
        (fun i => if i = 0 then 1 else if i = 1 then 0
                  else if i = 2 then -p23 else -p24),
        (fun i => if i = 0 then 0 else if i = 1 then 1
                  else if i = 2 then p13 else p14),
        ?_⟩
      ext <;> simp [pluckerCoordinates, hp12] <;> linarith
  · rintro ⟨u, v, huv⟩
    rw [hu v] at *
    exact decomposable_coordinates_obey_klein u v

end Geometry
end M311
