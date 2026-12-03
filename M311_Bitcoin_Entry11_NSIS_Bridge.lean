import M311_Bitcoin_Entry11_Frequency_IHO_SEB
import M311_Egan_Minkowski_Foundation

namespace M311
namespace Bitcoin
namespace Entry11

open M311.Core

/-!
Entry 11 NSIS bridge.

Connects the Channel 37/IHO/SEB controller state to the recovered
Minkowski and spectral data types. The original Egan Value equation remains
an explicit source-recovery obligation; this module does not invent it.
-/

abbrev SpacetimePoint := Fin 4 → ℚ
abbrev EganValueSource := M311.Core.EganValueSpec

structure NSISMiningState where
  controller : FrequencyState
  spacetime : SpacetimePoint
  spectral : M311.Core.SpectralState
  eganSource : Option EganValueSource

/-- Minkowski quadratic form attached to the Entry 11 state. -/
def stateMinkowskiValue (s : NSISMiningState) : ℚ :=
  M311.Core.minkowskiMetric s.spacetime

/-- Entry admissibility is inherited from the independently defined controller contract. -/
def NSISControllerAdmissible (s : NSISMiningState) : Prop :=
  EntryAdmissible s.controller

/--
Apply a proved Minkowski isometry while updating only the spacetime coordinate.
Controller and spectral data are preserved by construction.
-/
def applyMinkowskiStage
    (stage : M311.Core.MinkowskiStage)
    (s : NSISMiningState) : NSISMiningState :=
  { s with spacetime := stage.transform s.spacetime }

theorem minkowski_value_preserved
    (stage : M311.Core.MinkowskiStage)
    (s : NSISMiningState) :
    stateMinkowskiValue (applyMinkowskiStage stage s) =
      stateMinkowskiValue s := by
  exact stage.preserves_metric s.spacetime

theorem controller_preserved_by_minkowski_stage
    (stage : M311.Core.MinkowskiStage)
    (s : NSISMiningState) :
    (applyMinkowskiStage stage s).controller = s.controller := rfl

theorem spectral_data_preserved_by_minkowski_stage
    (stage : M311.Core.MinkowskiStage)
    (s : NSISMiningState) :
    (applyMinkowskiStage stage s).spectral = s.spectral := rfl

/-- SEB controller transition lifted to the full NSIS mining state. -/
def NSISSEBTransition (a b : NSISMiningState) : Prop :=
  SEBTransition a.controller b.controller

theorem nsis_seb_preserves_cycle_order
    {a b : NSISMiningState}
    (h : NSISSEBTransition a b) :
    a.controller.cycle ≤ b.controller.cycle :=
  seb_cycle_monotone h

theorem nsis_seb_preserves_entry_admissibility
    {a b : NSISMiningState}
    (h : NSISSEBTransition a b) :
    EntryAdmissible b.controller :=
  seb_preserves_entry_admissible h

/--
An explicit marker for the missing historical Egan Value equation.
A future source-backed definition can populate eganSource without changing
the rest of the state representation.
-/
def EganEquationRecovered (s : NSISMiningState) : Prop :=
  ∃ spec, s.eganSource = some spec

theorem controller_admissibility_preserved_by_minkowski_stage
    (stage : M311.Core.MinkowskiStage)
    (s : NSISMiningState) :
    NSISControllerAdmissible (applyMinkowskiStage stage s) ↔
      NSISControllerAdmissible s := Iff.rfl

end Entry11
end Bitcoin
end M311
