import M311_Plucker_Klein
import M311_IHO_Additive
import M311_Bitcoin_Entry11_Frequency_IHO_SEB

/-!
# M-311 Plucker–IHO–Frequency coupling

A single state carries concrete Gr(2,4) factor charts and the Channel-37
frequency/SEB controller. The IHO operator is modulated by the exact rational
frequency multiplier, coerced into the real-valued operator domain. Each chart
stores its Klein proof, so admissibility is part of the state rather than an
external annotation.

This module proves algebraic coupling, symmetry, nonnegativity, and
preservation of the Plucker and frequency admissibility invariants. It does
not claim that this controller alone guarantees SAT reachability.
-/

namespace M311
namespace Geometry
namespace Resonance

open M311.Geometry.IHO
open M311.Bitcoin.Entry11

/-- The coupled state: actual Plucker factor charts plus Channel-37 state. -/
structure PluckerIHOFrequencyState (n : Nat) where
  charts : Fin n → FactorChart
  frequency : FrequencyState

/-- Every chart is decomposable/Klein-valid and the controller is admissible. -/
def StateAdmissible {n : Nat} (s : PluckerIHOFrequencyState n) : Prop :=
  EntryAdmissible s.frequency ∧
    ∀ i : Fin n, KleinRelation (s.charts i).coordinates

/-- Exact frequency-modulated additive IHO matrix entry in the real domain. -/
def resonantOperatorEntry {n : Nat}
    (s : PluckerIHOFrequencyState n) (i j : Fin n) : ℝ :=
  s.frequency.multiplier * operatorEntryReal s.charts i j

/-- The frequency multiplier is strictly positive in either SEB mode. -/
theorem modeMultiplier_positive (m : FrequencyMode) :
    0 < modeMultiplier m := by
  cases m <;> norm_num [modeMultiplier, multiplierLow, multiplierHigh]

/-- The coupled IHO operator remains symmetric at every admissible state. -/
theorem resonantOperatorEntry_symmetric {n : Nat}
    (s : PluckerIHOFrequencyState n) (i j : Fin n) :
    resonantOperatorEntry s i j = resonantOperatorEntry s j i := by
  unfold resonantOperatorEntry
  rw [operatorEntryReal_symmetric]

/-- The coupled IHO operator is entrywise nonnegative. -/
theorem resonantOperatorEntry_nonnegative {n : Nat}
    (s : PluckerIHOFrequencyState n) (i j : Fin n)
    (hfreq : 0 < s.frequency.multiplier) :
    0 ≤ resonantOperatorEntry s i j := by
  unfold resonantOperatorEntry
  exact mul_nonneg (le_of_lt (by exact_mod_cast hfreq))
    (operatorEntryReal_nonnegative s.charts i j)

/-- A valid coupled state has a Klein-valid chart at every population index. -/
theorem state_chart_klein {n : Nat}
    (s : PluckerIHOFrequencyState n) (h : StateAdmissible s)
    (i : Fin n) : KleinRelation (s.charts i).coordinates :=
  h.2 i

/-- SEB transition lifts to the coupled state without losing chart validity. -/
def PluckerIHOFrequencyTransition {n : Nat}
    (a b : PluckerIHOFrequencyState n) : Prop :=
  SEBTransition a.frequency b.frequency ∧
    (∀ i : Fin n, KleinRelation (b.charts i).coordinates)

/-- The lifted transition preserves frequency/IHO band admissibility and Klein validity. -/
theorem transition_preserves_admissibility {n : Nat}
    {a b : PluckerIHOFrequencyState n}
    (h : PluckerIHOFrequencyTransition a b)
    (ha : StateAdmissible a) :
    StateAdmissible b := by
  exact ⟨seb_preserves_entry_admissible h.1, h.2⟩

/-- The resonant operator is symmetric after every lifted transition. -/
theorem transition_preserves_operator_symmetry {n : Nat}
    {a b : PluckerIHOFrequencyState n}
    (h : PluckerIHOFrequencyTransition a b)
    (i j : Fin n) :
    resonantOperatorEntry b i j = resonantOperatorEntry b j i :=
  resonantOperatorEntry_symmetric b i j

/-- The mode-selected multiplier remains positive after every SEB transition. -/
theorem transition_preserves_positive_multiplier {n : Nat}
    {a b : PluckerIHOFrequencyState n}
    (h : PluckerIHOFrequencyTransition a b) :
    0 < b.frequency.multiplier := by
  have hm : b.frequency.multiplier = modeMultiplier b.frequency.mode :=
    h.1.2.1.2
  rw [hm]
  exact modeMultiplier_positive b.frequency.mode

end Resonance
end Geometry
end M311
