import M311_Unified_Boolean_Plucker_IHO_SEB
import M311_Population_Spectral_SEB

/-!
# Resonance-ranked Pluecker / frequency / IHO state

This module makes the geometric projection and the fixed-point Channel 37/IHO
state participate in one candidate-ranking relation. A proposed coordinate
flip is ranked by the Pluecker support of the resulting Boolean assignment,
the exact frequency and IHO ticks, and the SEB mode. The selected transition
recomputes the Pluecker projection from the new Boolean assignment and advances
the integer SEB controller.

This is an integration layer, not a universal SAT solver theorem. In
particular, maximal resonance rank is not assumed to imply lower Boolean
energy, global reachability, or polynomial complexity.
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

/-- Exact resonance ranking: geometric support, frequency, IHO, mode, and
cycle all participate. No target assignment or clause-satisfaction result
is used by this score. -/
def resonanceRank (s : State) (a : Assignment 8) : Nat :=
  pluckerSupport a +
  s.frequency.frequencyTick.natAbs +
  s.frequency.ihoTick.natAbs +
  (if s.frequency.mode = .high then 1 else 0) +
  s.frequency.cycle

/-- Score a proposed coordinate transition using its resulting Pluecker
projection and the current frequency/IHO controller state. -/
def coordinateResonanceScore (s : State) (i : Fin 8) : Nat :=
  resonanceRank s (flipBooleanCoordinate
    (Classical.choice (by
      classical
      exact ⟨s.candidates.choose, Finset.choose_mem (by
        classical
        exact Finset.univ_nonempty)⟩)) i)

/-- A coordinate is resonance-maximal when no other coordinate has a
strictly greater score. This makes the ranking rule explicit and checkable. -/
def ResonanceMaximal (s : State) (i : Fin 8) : Prop :=
  ∀ j : Fin 8, coordinateResonanceScore s j ≤ coordinateResonanceScore s i

/-- A source-backed coupled transition: flip a resonance-maximal Boolean
coordinate, recompute its Pluecker projection from the new assignment, and
advance the exact integer SEB frequency/IHO controller. -/
def resonantStepAt (s : State) (i : Fin 8) : State :=
  { candidates := {flipBooleanCoordinate
      (Classical.choice (by
        classical
        exact ⟨s.candidates.choose, Finset.choose_mem (by
          classical
          exact Finset.univ_nonempty)⟩)) i}
    frequency := integerSEBStep s.frequency }

/-- The geometric projection of every assignment remains on the Klein
quadric after a resonance-ranked coordinate flip. -/
theorem resonantStepAt_plucker_klein (s : State) (i : Fin 8) :
    PluckerCodeKlein (assignmentPlucker
      (flipBooleanCoordinate
        (Classical.choice (by
          classical
          exact ⟨s.candidates.choose, Finset.choose_mem (by
            classical
            exact Finset.univ_nonempty)⟩)) i)) :=
  boolean_projection_satisfies_klein _

/-- The frequency/IHO controller advances its cycle on every coupled step. -/
theorem resonantStepAt_cycle_progress (s : State) (i : Fin 8) :
    s.frequency.cycle < (resonantStepAt s i).frequency.cycle := by
  simp [resonantStepAt, integerSEBStep]

/-- Under the calibrated integer bounds, the frequency/IHO component of
the coupled transition is a valid rational SEB transition. -/
theorem resonantStepAt_frequency_SEB (s : State) (i : Fin 8)
    (h : FrequencyIHOCodeAdmissible s.frequency) :
    SEBTransition (decodeFrequencyIHO s.frequency)
      (decodeFrequencyIHO (resonantStepAt s i).frequency) := by
  simpa [resonantStepAt] using
    decode_integerSEBStep_is_SEBTransition s.frequency h

end Unified
end M311
