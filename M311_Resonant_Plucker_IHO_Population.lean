import M311_Unified_Boolean_Plucker_IHO_SEB

/-!
# Resonance-ranked Pluecker / frequency / IHO state

This module makes the geometric projection and the fixed-point Channel 37/IHO
state participate in one candidate-ranking relation. A proposed coordinate
flip is ranked by the Pluecker support of the resulting Boolean assignment,
the exact frequency and IHO ticks, the SEB mode, and cycle. The selected
transition recomputes the Pluecker projection from the new Boolean assignment
and advances the integer SEB controller.

This is an integration layer, not a universal SAT solver theorem. Maximal
resonance rank is not assumed to imply lower Boolean energy, global
reachability, or polynomial complexity.
-/

namespace M311
namespace Unified

open M311.Complexity.SAT
open M311.Encoding
open M311.Geometry
open M311.Bitcoin.Entry11

/-- Flip exactly one Boolean coordinate in the eight-variable state. -/
def flipBooleanCoordinate (a : Assignment 8) (i : Fin 8) : Assignment 8 :=
  fun j => if j = i then !(a j) else a j

/-- Number of nonzero serialized Pluecker coordinates. -/
def pluckerSupport (a : Assignment 8) : Nat :=
  (Finset.univ.filter fun k => assignmentPlucker a k ≠ 0).card

/-- Unified state carrying the Boolean conformation and exact frequency/IHO
controller code. The Pluecker coordinates are recomputed from the Boolean
conformation, preventing a stale or independently edited geometry payload. -/
structure ResonanceState where
  assignment : Assignment 8
  frequency : FrequencyIHOCode
  deriving DecidableEq

/-- Frequency/IHO-weighted Pluecker resonance score. Each of the six
geometric slots receives a weight determined by its slot index, the current
frequency tick, the IHO tick, and the SEB mode. Thus frequency and IHO affect
the relative ranking of different Pluecker-coordinate patterns, not merely
an additive constant shared by all candidates. -/
def pluckerIHOResonanceScore (s : ResonanceState)
    (a : Assignment 8) : Nat :=
  ∑ k : Fin 6,
    if assignmentPlucker a k ≠ 0 then
      1 + ((k.val + s.frequency.frequencyTick.natAbs +
        s.frequency.ihoTick.natAbs +
        (if s.frequency.mode = .high then 1 else 0)) % 7)
    else 0

/-- Exact resonance ranking: frequency/IHO-weighted Pluecker participation
plus the monotone SEB cycle coordinate. No target assignment or clause-
satisfaction result is used by this score. -/
def resonanceRank (s : ResonanceState) (a : Assignment 8) : Nat :=
  pluckerIHOResonanceScore s a + s.frequency.cycle

/-- Score a proposed coordinate transition using its resulting Pluecker
projection and the current frequency/IHO controller state. -/
def coordinateResonanceScore (s : ResonanceState) (i : Fin 8) : Nat :=
  resonanceRank s (flipBooleanCoordinate s.assignment i)

/-- A coordinate is resonance-maximal when no other coordinate has a
strictly greater score. This makes the ranking rule explicit and checkable. -/
def ResonanceMaximal (s : ResonanceState) (i : Fin 8) : Prop :=
  ∀ j : Fin 8, coordinateResonanceScore s j ≤ coordinateResonanceScore s i

/-- A coupled transition: flip a selected coordinate, recompute its Pluecker
projection from the new assignment, and advance the exact integer SEB
frequency/IHO controller. -/
def resonantStepAt (s : ResonanceState) (i : Fin 8) : ResonanceState :=
  { assignment := flipBooleanCoordinate s.assignment i
    frequency := integerSEBStep s.frequency }

/-- The geometric projection of every assignment remains on the Klein
quadric after a resonance-ranked coordinate flip. -/
theorem resonantStepAt_plucker_klein (s : ResonanceState) (i : Fin 8) :
    PluckerCodeKlein
      (assignmentPlucker (resonantStepAt s i).assignment) :=
  boolean_projection_satisfies_klein _

/-- The frequency/IHO controller advances its cycle on every coupled step. -/
theorem resonantStepAt_cycle_progress (s : ResonanceState) (i : Fin 8) :
    s.frequency.cycle < (resonantStepAt s i).frequency.cycle := by
  simp [resonantStepAt, integerSEBStep]

/-- Under the calibrated integer bounds, the frequency/IHO component of
the coupled transition is a valid rational SEB transition. -/
theorem resonantStepAt_frequency_SEB (s : ResonanceState) (i : Fin 8)
    (h : FrequencyIHOCodeAdmissible s.frequency) :
    SEBTransition (decodeFrequencyIHO s.frequency)
      (decodeFrequencyIHO (resonantStepAt s i).frequency) := by
  simpa [resonantStepAt] using
    decode_integerSEBStep_is_SEBTransition s.frequency h

/-- The score used for coordinate ranking explicitly depends on the
Pluecker projection of the resulting Boolean conformation. -/
theorem coordinate_score_uses_plucker (s : ResonanceState) (i : Fin 8) :
    coordinateResonanceScore s i =
      pluckerIHOResonanceScore s (flipBooleanCoordinate s.assignment i) +
      s.frequency.cycle := rfl

/-- A resonance-maximal transition is at least as highly ranked as every
alternative one-coordinate perturbation. -/
theorem maximal_coordinate_dominates (s : ResonanceState) (i : Fin 8)
    (h : ResonanceMaximal s i) :
    ∀ j : Fin 8, coordinateResonanceScore s j ≤
      coordinateResonanceScore s i := h

end Unified
end M311
