import M311_Plucker_Frame_Action

/-!
# M-311: exact rational two-mode IHO/Cayley lift on Gr(2,4)

The four ambient coordinates are ordered (q₁,p₁,q₂,p₂).  The lift is the
direct sum of two copies of the exact scalar IHO Cayley update.  This gives
a concrete rational 4×4 specialization of the frame action; it does not
assert that the still-separate CNF/SEB coupling has been derived here.
-/

namespace M311
namespace Complexity
namespace Rotor

open M311.Geometry

/-- Common diagonal coefficient of the exact Cayley phase update. -/
def ihoCayleyDiag (f : IHOFrequency) : ℚ :=
  (1 + cayleyA ^ 2) / (1 - cayleyA ^ 2)

/-- q-to-p coefficient in the exact Cayley phase update. -/
def ihoCayleyQP (f : IHOFrequency) : ℚ :=
  f.step / (1 - cayleyA ^ 2)

/-- p-to-q coefficient in the exact Cayley phase update. -/
def ihoCayleyPQ (f : IHOFrequency) : ℚ :=
  (f.step * f.omega ^ 2) / (1 - cayleyA ^ 2)

/-- Exact two-mode lift on (q₁,p₁,q₂,p₂), with no floating-point entries. -/
def twoModeIhoCayleyLift4 (f : IHOFrequency) :
    Matrix (Fin 4) (Fin 4) ℚ :=
  !![ihoCayleyDiag f, ihoCayleyQP f, 0, 0;
     ihoCayleyPQ f, ihoCayleyDiag f, 0, 0;
     0, 0, ihoCayleyDiag f, ihoCayleyQP f;
     0, 0, ihoCayleyPQ f, ihoCayleyDiag f]

/-- The lifted matrix is exactly two independent copies of the scalar
    Cayley coefficient matrix used by ihoCayleyStep. -/
theorem twoModeIhoCayleyLift4_blocks
    (f : IHOFrequency) :
    twoModeIhoCayleyLift4 f =
      !![ihoCayleyDiag f, ihoCayleyQP f, 0, 0;
         ihoCayleyPQ f, ihoCayleyDiag f, 0, 0;
         0, 0, ihoCayleyDiag f, ihoCayleyQP f;
         0, 0, ihoCayleyPQ f, ihoCayleyDiag f] := rfl

/-- The actual IHO/Cayley lift preserves the Klein quadric under its
    induced action on both spanning vectors. -/
theorem twoModeIhoCayleyLift4_preserves_klein
    (f : IHOFrequency) (F : PluckerFrame4) :
    KleinRelationRat
      (frameCoordinates
        (actFrame4 (twoModeIhoCayleyLift4 f) F)) := by
  exact actFrame4_preserves_klein (twoModeIhoCayleyLift4 f) F

/-- The lifted frame action remains represented by the wedge of its
    transformed spanning vectors. -/
theorem twoModeIhoCayleyLift4_coordinates_are_wedge
    (f : IHOFrequency) (F : PluckerFrame4) :
    frameCoordinates
      (actFrame4 (twoModeIhoCayleyLift4 f) F) =
        PluckerRat.ofVectors
          ((twoModeIhoCayleyLift4 f).mulVec F.u)
          ((twoModeIhoCayleyLift4 f).mulVec F.v) := by
  exact actFrame4_coordinates_are_wedge
    (twoModeIhoCayleyLift4 f) F

#print axioms twoModeIhoCayleyLift4_blocks
#print axioms twoModeIhoCayleyLift4_preserves_klein
#print axioms twoModeIhoCayleyLift4_coordinates_are_wedge

end Rotor
end Complexity
end M311
