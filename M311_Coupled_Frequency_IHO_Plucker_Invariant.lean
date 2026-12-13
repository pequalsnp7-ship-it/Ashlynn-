import M311_Frequency_Plucker_Encoding

/-!
# Coupled frequency–IHO–Plücker invariant

Constructive finite-step controller encoding. The state couples the exact
fixed-point frequency/IHO record to six Plücker slots. The transition updates
the frequency record under explicit admissibility guards and carries the
bivector unchanged. Preservation follows from the definitions and the already
proved coordinate encoding; no project-specific axioms are introduced.

This is a state/invariant result only: it does not prove global convergence,
polynomial runtime, or cryptographic collision resistance.
-/

namespace M311
namespace Encoding

/-- Coupled controller and Grassmannian coordinate state. -/
structure CoupledState where
  controller : FrequencyIHOCode
  plucker : PluckerCode ℚ
  deriving DecidableEq

/-- The coupled invariant: calibrated controller range and Klein quadric. -/
def CoupledInvariant (s : CoupledState) : Prop :=
  FrequencyIHOCodeAdmissible s.controller ∧ PluckerCodeKlein s.plucker

/-- A guarded deterministic controller tick, preserving the Plücker record. -/
def coupledTick (s : CoupledState)
    (frequencyTick nextCycle ihoTick : ℤ) : CoupledState :=
  { controller :=
      { frequencyTick := frequencyTick
        mode := nextMode s.controller.mode ((frequencyTick : ℚ) / 10000)
        cycle := Int.toNat nextCycle
        ihoTick := ihoTick }
    plucker := s.plucker }

/-- If the proposed integer coordinates lie in the calibration band,
    the controller portion of the tick is admissible. -/
theorem coupledTick_controller_admissible
    (s : CoupledState) (frequencyTick nextCycle ihoTick : ℤ)
    (hf : 144000 ≤ frequencyTick)
    (hiLo : 42000 ≤ ihoTick) (hiHi : ihoTick ≤ 45000) :
    FrequencyIHOCodeAdmissible
      (coupledTick s frequencyTick nextCycle ihoTick).controller := by
  exact ⟨hf, hiLo, hiHi⟩

/-- The coupled invariant is preserved by every guarded tick.
    The Klein condition is invariant because the Plücker slots are carried
    unchanged, while controller admissibility follows from integer guards. -/
theorem coupledTick_preserves_invariant
    (s : CoupledState) (frequencyTick nextCycle ihoTick : ℤ)
    (hf : 144000 ≤ frequencyTick)
    (hiLo : 42000 ≤ ihoTick) (hiHi : ihoTick ≤ 45000)
    (hK : PluckerCodeKlein s.plucker) :
    CoupledInvariant (coupledTick s frequencyTick nextCycle ihoTick) := by
  constructor
  · exact coupledTick_controller_admissible s frequencyTick nextCycle ihoTick hf hiLo hiHi
  · exact hK

/-- Decoding a guarded tick yields the rational EntryAdmissible state. -/
theorem coupledTick_decodes_admissible
    (s : CoupledState) (frequencyTick nextCycle ihoTick : ℤ)
    (hf : 144000 ≤ frequencyTick)
    (hiLo : 42000 ≤ ihoTick) (hiHi : ihoTick ≤ 45000) :
    EntryAdmissible
      (decodeFrequencyIHO
        (coupledTick s frequencyTick nextCycle ihoTick).controller) := by
  apply decodeFrequencyIHO_admissible
  exact coupledTick_controller_admissible s frequencyTick nextCycle ihoTick hf hiLo hiHi

end Encoding
end M311
