import Mathlib
import M311_IHO_Frequency_Plucker

/-!
# M-311: exterior-square action on Gr(2,4)

A two-frame (u,v) represents the decomposable bivector u ∧ v.
A linear map A on the four-dimensional ambient space acts on both frame
vectors. The induced action therefore remains on the Klein quadric.
This is the exact frame-level invariant needed before specializing A to
the lifted IHO/Cayley rotor.
-/

namespace M311
namespace Geometry

/-- Ordered two-frame in the four-dimensional rational ambient space. -/
structure PluckerFrame4 where
  u : Fin 4 → ℚ
  v : Fin 4 → ℚ

/-- The six Plücker coordinates of a frame. -/
def frameCoordinates (F : PluckerFrame4) : PluckerRat :=
  PluckerRat.ofVectors F.u F.v

/-- Linear action of a rational 4×4 matrix on a frame. -/
def actFrame4 (A : Matrix (Fin 4) (Fin 4) ℚ)
    (F : PluckerFrame4) : PluckerFrame4 :=
  ⟨A.mulVec F.u, A.mulVec F.v⟩

/-- Every frame represents a point on the Klein quadric. -/
theorem frameCoordinates_on_klein (F : PluckerFrame4) :
    KleinRelationRat (frameCoordinates F) := by
  exact wedge_coordinates_satisfy_klein F.u F.v

/-- Exterior-square invariance: every linear ambient transformation sends
    a decomposable frame to another decomposable frame on Gr(2,4). -/
theorem actFrame4_preserves_klein
    (A : Matrix (Fin 4) (Fin 4) ℚ) (F : PluckerFrame4) :
    KleinRelationRat (frameCoordinates (actFrame4 A F)) := by
  exact wedge_coordinates_satisfy_klein (A.mulVec F.u) (A.mulVec F.v)

/-- The induced action is represented by transforming both spanning
    vectors, rather than independently mutating six unconstrained values. -/
theorem actFrame4_coordinates_are_wedge
    (A : Matrix (Fin 4) (Fin 4) ℚ) (F : PluckerFrame4) :
    frameCoordinates (actFrame4 A F) =
      PluckerRat.ofVectors (A.mulVec F.u) (A.mulVec F.v) := rfl

#print axioms frameCoordinates_on_klein
#print axioms actFrame4_preserves_klein
#print axioms actFrame4_coordinates_are_wedge

end Geometry
end M311
