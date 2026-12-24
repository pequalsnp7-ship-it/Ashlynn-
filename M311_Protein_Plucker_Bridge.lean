import Mathlib
import M311_Protein_State
import M311_Plucker_Klein
import M311_Bitcoin_Entry11_Frequency_IHO_SEB

/-!
# Protein geometry bridge for M-311

A residue pair determines an oriented affine line in three-dimensional
coordinate space. Homogeneous coordinates embed that line in a four-dimensional
vector space. Its six bivector coordinates are constructed as u ∧ v, so the
Klein relation is derived algebraically rather than assumed.

The rotor action below changes the basis of the same 2-plane. It proves
projective/frame invariance, not a physical folding trajectory or a claim
that the plane-basis action alone predicts a native structure.
-/

namespace M311
namespace Protein
namespace GeometryBridge

open M311.Geometry

abbrev Vec4 := Fin 4 → ℤ

/-- Homogeneous lift of a residue coordinate (1,x,y,z). -/
def homogeneousPoint (r : Residue) : Vec4 :=
  fun i =>
    if i = 0 then 1
    else if i = 1 then r.x
    else if i = 2 then r.y
    else r.z

/-- Direction from residue a to residue b, with zero homogeneous component. -/
def residueDirection (a b : Residue) : Vec4 :=
  fun i =>
    if i = 0 then 0
    else if i = 1 then b.x - a.x
    else if i = 2 then b.y - a.y
    else b.z - a.z

/-- Six coordinates of the decomposable bivector u ∧ v. -/
def wedgeCoordinates (u v : Vec4) : PluckerCoordinates :=
  ⟨u 0 * v 1 - u 1 * v 0,
   u 0 * v 2 - u 2 * v 0,
   u 0 * v 3 - u 3 * v 0,
   u 1 * v 2 - u 2 * v 1,
   u 1 * v 3 - u 3 * v 1,
   u 2 * v 3 - u 3 * v 2⟩

/-- The actual protein residue-pair encoder into Gr(2,4) coordinates. -/
def encodeResiduePair (a b : Residue) : PluckerCoordinates :=
  wedgeCoordinates (homogeneousPoint a) (residueDirection a b)

/-- Every bivector constructed as u ∧ v lies on the Klein quadric. -/
theorem wedge_coordinates_satisfy_klein (u v : Vec4) :
    KleinRelation (wedgeCoordinates u v) := by
  simp [KleinRelation, wedgeCoordinates]
  ring

/-- The residue-pair Plücker bridge derives the Klein constraint from coordinates. -/
theorem residue_pair_satisfies_klein (a b : Residue) :
    KleinRelation (encodeResiduePair a b) := by
  exact wedge_coordinates_satisfy_klein
    (homogeneousPoint a) (residueDirection a b)

/-- Pair encoding uses the supplied coordinates directly. -/
theorem residue_pair_encoder_exact (a b : Residue) :
    encodeResiduePair a b =
      wedgeCoordinates (homogeneousPoint a) (residueDirection a b) := rfl

/-- A frame is an ordered pair of four-dimensional vectors spanning a 2-plane. -/
structure Frame where
  first : Vec4
  second : Vec4
  deriving Repr

def framePlucker (f : Frame) : PluckerCoordinates :=
  wedgeCoordinates f.first f.second

theorem frame_plucker_on_klein (f : Frame) :
    KleinRelation (framePlucker f) :=
  wedge_coordinates_satisfy_klein f.first f.second

/-- Integer linear combination of two frame vectors. -/
def linearMix (a b : ℤ) (u v : Vec4) : Vec4 :=
  fun i => a * u i + b * v i

/-- Change of basis within the same 2-plane, with exact integer coefficients. -/
def rotorFrame (a b c d : ℤ) (f : Frame) : Frame :=
  { first := linearMix a b f.first f.second
    second := linearMix c d f.first f.second }

/-- Under a 2×2 frame change, the bivector is multiplied by the determinant. -/
theorem rotorFrame_plucker (a b c d : ℤ) (f : Frame) :
    framePlucker (rotorFrame a b c d f) =
      scale (a*d - b*c) (framePlucker f) := by
  apply PluckerCoordinates.ext <;>
    simp [framePlucker, rotorFrame, linearMix, wedgeCoordinates, scale] <;> ring

/-- The Klein constraint is invariant under every exact frame rotor. -/
theorem rotorFrame_preserves_klein (a b c d : ℤ) (f : Frame)
    (h : KleinRelation (framePlucker f)) :
    KleinRelation (framePlucker (rotorFrame a b c d f)) := by
  rw [rotorFrame_plucker]
  exact klein_relation_scale (a*d - b*c) (framePlucker f) h

/-- A protein rotor state couples the geometric frame to the IHO/SEB controller. -/
structure RotorState where
  frame : Frame
  controller : M311.Bitcoin.Entry11.FrequencyState
  deriving Repr

/-- One controller-guided frame-basis transition. -/
def RotorTransition (a b c d : ℤ) (s t : RotorState) : Prop :=
  M311.Bitcoin.Entry11.SEBTransition s.controller t.controller ∧
  t.frame = rotorFrame a b c d s.frame

/-- Every rotor transition preserves the geometric Klein invariant. -/
theorem rotor_transition_preserves_klein
    (a b c d : ℤ) (s t : RotorState)
    (hGeom : KleinRelation (framePlucker s.frame))
    (hStep : RotorTransition a b c d s t) :
    KleinRelation (framePlucker t.frame) := by
  rw [hStep.2]
  exact rotorFrame_preserves_klein a b c d s.frame hGeom

/-- SEB cycle monotonicity is inherited by the coupled protein state. -/
theorem rotor_transition_cycle_monotone
    (a b c d : ℤ) (s t : RotorState)
    (hStep : RotorTransition a b c d s t) :
    s.controller.cycle ≤ t.controller.cycle :=
  M311.Bitcoin.Entry11.seb_cycle_monotone hStep.1

/-- IHO band admissibility is preserved by the SEB controller transition. -/
theorem rotor_transition_iho_admissible
    (a b c d : ℤ) (s t : RotorState)
    (hStep : RotorTransition a b c d s t) :
    M311.Bitcoin.Entry11.IHOAdmissible t.controller :=
  M311.Bitcoin.Entry11.seb_transition_iho_admissible hStep.1

end GeometryBridge
end Protein
end M311
