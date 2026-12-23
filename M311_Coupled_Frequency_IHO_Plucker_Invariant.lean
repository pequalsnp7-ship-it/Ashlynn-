import M311_Frequency_Plucker_Encoding

/-!
# Coupled frequency–IHO–Plücker invariant

Constructive finite-step controller encoding. The state couples exact
fixed-point frequency/IHO data to six Plücker slots. A guarded tick updates
controller fields and carries the bivector unchanged. This proves preservation
of the encoded invariant, not global convergence or polynomial runtime.
-/

namespace M311
namespace Encoding

open M311.Bitcoin.Entry11

structure CoupledState where
  controller : FrequencyIHOCode
  plucker : PluckerCode ℚ
  deriving DecidableEq, Repr

def CoupledInvariant (s : CoupledState) : Prop :=
  FrequencyIHOCodeAdmissible s.controller ∧ PluckerCodeKlein s.plucker

/-- Deterministic guarded tick; the natural-valued cycle cannot wrap negative. -/
def coupledTick (s : CoupledState)
    (frequencyTick ihoTick : ℤ) (nextCycle : ℕ) : CoupledState :=
  { controller :=
      { frequencyTick := frequencyTick
        mode := nextMode s.controller.mode ((frequencyTick : ℚ) / 10000)
        cycle := nextCycle
        ihoTick := ihoTick }
    plucker := s.plucker }

theorem coupledTick_controller_admissible
    (s : CoupledState) (frequencyTick ihoTick : ℤ) (nextCycle : ℕ)
    (hf : 144000 ≤ frequencyTick)
    (hiLo : 42000 ≤ ihoTick) (hiHi : ihoTick ≤ 45000) :
    FrequencyIHOCodeAdmissible
      (coupledTick s frequencyTick ihoTick nextCycle).controller := by
  exact ⟨hf, hiLo, hiHi⟩

theorem coupledTick_preserves_invariant
    (s : CoupledState) (frequencyTick ihoTick : ℤ) (nextCycle : ℕ)
    (hf : 144000 ≤ frequencyTick)
    (hiLo : 42000 ≤ ihoTick) (hiHi : ihoTick ≤ 45000)
    (hK : PluckerCodeKlein s.plucker) :
    CoupledInvariant (coupledTick s frequencyTick ihoTick nextCycle) := by
  constructor
  · exact coupledTick_controller_admissible s frequencyTick ihoTick nextCycle hf hiLo hiHi
  · exact hK

theorem coupledTick_decodes_admissible
    (s : CoupledState) (frequencyTick ihoTick : ℤ) (nextCycle : ℕ)
    (hf : 144000 ≤ frequencyTick)
    (hiLo : 42000 ≤ ihoTick) (hiHi : ihoTick ≤ 45000) :
    EntryAdmissible
      (decodeFrequencyIHO
        (coupledTick s frequencyTick ihoTick nextCycle).controller) := by
  apply decodeFrequencyIHO_admissible
  exact coupledTick_controller_admissible s frequencyTick ihoTick nextCycle hf hiLo hiHi

end Encoding
end M311
