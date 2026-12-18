import M311_Boolean_Problem_Encoding
import M311_IHO_Frequency_Plucker_Exact
import M311_Coupled_Population_Dynamics

/-!
# Unified M-311 state and Boolean/dynamics commuting bridge

The state carries the original Boolean CNF and its input-derived population,
together with the exact IHO/SEB frequency controller and Gr(2,4) Plücker
coordinates. Spectral participation is recomputed from the current Boolean
population using the exact consensus/transverse SEB decomposition.

The Boolean transition is the exact-spectrum M-311 coupled population
transition, including its coordinated two-coordinate resonance fallback:
when no admissible single-coordinate move exists, the controller evaluates
spectrally ranked coordinate pairs and accepts only a strict exact
Information-Lagrangian decrease. The frequency/Plücker pair is carried
without inventing a frequency-to-geometry causal equation. Thus the
commuting theorem below is a real refinement theorem for the Boolean
component and an identity/carry theorem for the other state component; it
does not claim that frequency or Plücker coordinates have already been made
causal inputs to the Boolean transition.
-/

namespace M311
namespace Unified

open M311.Complexity
open M311.Complexity.SAT
open M311.Complexity.BooleanEncoding
open M311.Complexity.InputCapacity
open M311.ExactIHOPlucker
open M311.Bitcoin.Entry11
open M311.Geometry

variable {n m : ℕ}

/-- Erase controller metadata to obtain the Boolean population consumed
by the already-defined exact-spectrum M-311 dynamics. -/
def booleanProjection (p : InputCapacity.Population n m) :
    CoupledPopulation.Population n (populationCapacity n m) :=
  fun r => (p r).1

/-- Reattach each role's clause-focus and phase metadata after the Boolean
population transition. The Boolean assignments come from the transition. -/
def restoreMetadata
    (template : InputCapacity.Population n m)
    (assignments : CoupledPopulation.Population n (populationCapacity n m)) :
    InputCapacity.Population n m :=
  fun r => (assignments r, (template r).2)

/-- Capacity-level transition: the exact spectral M-311 population update,
including coordinated resonance fallback when the single-coordinate layer
is stationary, with role metadata retained. -/
def stepCap (s : M311BooleanState n m) : M311BooleanState n m :=
  { s with
    population :=
      restoreMetadata s.population
        (CoupledPopulation.exactCoupledStep
          (booleanProjection s.population) s.formula) }

/-- The Boolean transition preserves the clause-focus and phase metadata
attached to every population role. -/
theorem stepCap_metadata_preserved
    (s : M311BooleanState n m) (r : Fin (populationCapacity n m)) :
    ((stepCap s).population r).2 = (s.population r).2 := by
  rfl

/-- The exact current-state spectral participation used for resonance
ranking. It is computed from the live Boolean population, not stored as
stale telemetry. -/
def resonanceSpectralRanking
    (s : M311BooleanState n m) : Fin n → ℕ :=
  fun i =>
    PopulationSpectrum.spectralParticipation
      (booleanProjection s.population) i

/-- Ranking at coordinate i is exactly the spectral participation of the
current population under the proved consensus/transverse decomposition. -/
theorem resonanceSpectralRanking_exact
    (s : M311BooleanState n m) (i : Fin n) :
    resonanceSpectralRanking s i =
      PopulationSpectrum.spectralParticipation
        (booleanProjection s.population) i := rfl

/-- Unified M-311 state: Boolean problem/population plus exact IHO/SEB
frequency and Plücker geometry state. Spectral ranking is derived from
the Boolean population by resonanceSpectralRanking. -/
structure M311State where
  boolean : M311BooleanState n m
  frequencyPlucker : FrequencyPluckerState

/-- Embed a Boolean problem state with its independent IHO/Plücker state. -/
def toM311 (b : M311BooleanState n m)
    (fp : FrequencyPluckerState) : M311State (n := n) (m := m) :=
  ⟨b, fp⟩

/-- Recover the Boolean problem state from the unified M-311 state. -/
def fromM311 (s : M311State (n := n) (m := m)) :
    M311BooleanState n m := s.boolean

/-- Boolean state round-trip through the unified representation. -/
theorem from_toM311 (b : M311BooleanState n m)
    (fp : FrequencyPluckerState) :
    fromM311 (toM311 b fp) = b := rfl

/-- Unified-state Boolean projection round-trip. -/
theorem to_fromM311 (s : M311State (n := n) (m := m)) :
    toM311 (fromM311 s) s.frequencyPlucker = s := by
  cases s
  rfl

/-- Unified transition: evolve the Boolean population with the integrated
M-311 spectral controller (single-coordinate stage followed by coordinated
pair resonance when needed) and carry the IHO/Plücker state unchanged. -/
def stepM311 (s : M311State (n := n) (m := m)) :
    M311State (n := n) (m := m) :=
  { s with boolean := stepCap s.boolean }

/-- Single-step commuting theorem: embedding then evolving is identical
to evolving the Boolean capacity state then embedding. -/
theorem stepM311_commutes
    (b : M311BooleanState n m) (fp : FrequencyPluckerState) :
    toM311 (stepCap b) fp =
      stepM311 (toM311 b fp) := rfl

/-- Iterated capacity-level trajectory. -/
def iterateCap (b : M311BooleanState n m) : ℕ → M311BooleanState n m
  | 0 => b
  | t + 1 => stepCap (iterateCap b t)

/-- Iterated unified M-311 trajectory. -/
def iterateM311 (s : M311State (n := n) (m := m)) :
    ℕ → M311State (n := n) (m := m)
  | 0 => s
  | t + 1 => stepM311 (iterateM311 s t)

/-- Iterated commuting theorem: the Boolean projection of every unified
M-311 trajectory is exactly the corresponding capacity-level trajectory. -/
theorem iterateM311_commutes
    (b : M311BooleanState n m) (fp : FrequencyPluckerState) (t : ℕ) :
    toM311 (iterateCap b t) fp =
      iterateM311 (toM311 b fp) t := by
  induction t with
  | zero => rfl
  | succ t ih =>
      change toM311 (stepCap (iterateCap b t)) fp =
        stepM311 (iterateM311 (toM311 b fp) t)
      rw [stepM311_commutes]
      rw [ih]

/-- The unified state retains exact joint IHO/SEB and Klein admissibility
whenever its frequency/Plücker component is jointly admissible. -/
theorem unified_joint_admissibility
    (s : M311State (n := n) (m := m))
    (h : JointAdmissible s.frequencyPlucker) :
    EntryAdmissible s.frequencyPlucker.controller ∧
      KleinRelation s.frequencyPlucker.plucker := h

end Unified
end M311
