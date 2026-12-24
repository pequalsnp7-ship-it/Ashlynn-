import Mathlib

/-!
# M-311 finite geometric-capacity interface

This module makes the finite-capacity claim explicit without silently
identifying finite dimension with finite state space.

Six Pluecker slots are represented at a declared precision/range B.
Each slot has 2*B+1 possible signed integer values. The Klein relation
selects a subtype of this finite ambient space.

The parameter B must later be instantiated with a proved polynomial
bound in the encoded formula length, and the actual Boolean-to-Pluecker
encoder and actual transition system must be shown to land in this type.
This file does not assume those application-specific facts.
-/

namespace M311
namespace Geometry
namespace Capacity

/-- Six fixed Pluecker coordinates, each represented in [-B, B]. -/
abbrev BoundedPluckerCoordinates (B : ℕ) :=
  Fin 6 → Fin (2 * B + 1)

/-- Decode a bounded slot to its signed integer coordinate. -/
def signedCoordinate {B : ℕ} (x : Fin (2 * B + 1)) : ℤ :=
  (x.val : ℤ) - (B : ℤ)

theorem signedCoordinate_lower {B : ℕ}
    (x : Fin (2 * B + 1)) :
    -(B : ℤ) ≤ signedCoordinate x := by
  simp [signedCoordinate]
  omega

theorem signedCoordinate_upper {B : ℕ}
    (x : Fin (2 * B + 1)) :
    signedCoordinate x ≤ (B : ℤ) := by
  simp [signedCoordinate]
  omega

/-- The six decoded integer coordinates obey the Klein quadric equation. -/
def KleinRelation {B : ℕ} (p : BoundedPluckerCoordinates B) : Prop :=
  signedCoordinate (p 0) * signedCoordinate (p 5)
    - signedCoordinate (p 1) * signedCoordinate (p 4)
    + signedCoordinate (p 2) * signedCoordinate (p 3) = 0

/-- The admissible geometric states at declared coordinate bound B. -/
abbrev GeometricState (B : ℕ) :=
  { p : BoundedPluckerCoordinates B // KleinRelation p }

/-- The ambient six-coordinate representation has exactly (2B+1)^6 states. -/
theorem ambient_capacity (B : ℕ) :
    Fintype.card (BoundedPluckerCoordinates B) = (2 * B + 1) ^ 6 := by
  simp [BoundedPluckerCoordinates]

/-- Imposing the Klein relation cannot increase the finite state capacity. -/
theorem geometric_capacity_le (B : ℕ) :
    Fintype.card (GeometricState B) ≤ (2 * B + 1) ^ 6 := by
  classical
  calc
    Fintype.card (GeometricState B)
        ≤ Fintype.card (BoundedPluckerCoordinates B) :=
          Fintype.card_subtype_le
    _ = (2 * B + 1) ^ 6 := ambient_capacity B

/-- Every coordinate of every admissible state stays within the declared cap. -/
theorem state_coordinates_bounded {B : ℕ}
    (s : GeometricState B) (i : Fin 6) :
    -(B : ℤ) ≤ signedCoordinate (s.val i)
      ∧ signedCoordinate (s.val i) ≤ (B : ℤ) :=
  ⟨signedCoordinate_lower (s.val i), signedCoordinate_upper (s.val i)⟩

/--
A transition relation over this state type is capacity-preserving by
construction. The real M-311 transition relation must be connected to
this typed state space by a separate bridge theorem.
-/
def CapacityBoundedStep (B : ℕ) :
    GeometricState B → GeometricState B → Prop :=
  fun _ _ => True

theorem capacity_bounded_step_closed {B : ℕ}
    {a b : GeometricState B} (_h : CapacityBoundedStep B a b) :
    b ∈ Set.univ := by
  simp

end Capacity
end Geometry
end M311
