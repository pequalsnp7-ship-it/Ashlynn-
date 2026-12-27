import M311_SAT_Readout64
import M311_SAT_3Var_Canonical_Bridge

/-!
# Channel-37 rotor to canonical step-64 SAT readout

This module wires the 64-transition Channel-37 rotor output directly into
the repository's canonical CNF verifier. The readout candidate is not an
independent caller-supplied assignment: it is exactly the decoder output of
the state returned by runRotor64.

The rotor remains parameterized by its supplied IHO/coherence functions and
schedule. This module proves the readout/refinement and verifier-soundness
boundary; it does not manufacture a recurrence or assert that every formula's
trajectory reaches a satisfying assignment.
-/

namespace M311
namespace Complexity
namespace SAT
namespace RotorReadout64

open Ashlynn3SATRotorBridgeChannel37
open Ashlynn3SATCanonicalBridge

/-- The state obtained by executing the full 64-input Channel-37 rotor fold. -/
def rotorStateAt64 {Pop : Type}
    (r : ParameterizedNewtonRotor Pop)
    (schedule : Fin 64 → Channel37Input) (init : Pop) : Pop :=
  runRotor64 r schedule init

/-- The actual rotor decoder, translated into the canonical assignment type. -/
def decodeRotorState {Pop : Type}
    (r : ParameterizedNewtonRotor Pop) (p : Pop) :
    Option (Assignment 3) :=
  some (toAssignment (r.decode p))

/-- Run the canonical step-64 readout on the actual Channel-37 rotor state. -/
def channel37RotorReadout64 {Pop : Type}
    (r : ParameterizedNewtonRotor Pop)
    (schedule : Fin 64 → Channel37Input) (init : Pop)
    (φ : Formula3) : ReadoutResult 3 :=
  readoutAt64
    (fun _ => rotorStateAt64 r schedule init)
    (decodeRotorState r)
    (toFormula φ)

/-- The candidate consumed by the verifier is definitionally the rotor's
    decoded output after all 64 Channel-37 transitions. -/
theorem channel37RotorReadout64_uses_actual_decode {Pop : Type}
    (r : ParameterizedNewtonRotor Pop)
    (schedule : Fin 64 → Channel37Input) (init : Pop)
    (φ : Formula3) :
    channel37RotorReadout64 r schedule init φ =
      verifyCandidate (toFormula φ)
        (some (toAssignment (readout64 r schedule init))) := by
  rfl

/-- If the actual 64-step rotor output is accepted, the canonical result is
    verified SAT with precisely that decoded candidate. -/
theorem channel37RotorReadout64_accepts_decoded_candidate {Pop : Type}
    (r : ParameterizedNewtonRotor Pop)
    (schedule : Fin 64 → Channel37Input) (init : Pop)
    (φ : Formula3)
    (hAccepted :
      checkWitness (toFormula φ)
        (toAssignment (readout64 r schedule init)) = true) :
    channel37RotorReadout64 r schedule init φ =
      .verifiedSat (toAssignment (readout64 r schedule init)) := by
  have hAccepted' :
      checkWitness (toFormula φ)
        (toAssignment (r.decode (runRotor64 r schedule init))) = true := by
    simpa [readout64] using hAccepted
  change verifyCandidate (toFormula φ)
    (some (toAssignment (r.decode (runRotor64 r schedule init)))) =
      .verifiedSat (toAssignment (r.decode (runRotor64 r schedule init)))
  simp [verifyCandidate, hAccepted']

/-- End-to-end conditional soundness: every candidate emitted as verified
    SAT by this rotor pipeline satisfies every clause of the original
    translated three-variable CNF. -/
theorem channel37RotorReadout64_sound {Pop : Type}
    (r : ParameterizedNewtonRotor Pop)
    (schedule : Fin 64 → Channel37Input) (init : Pop)
    (φ : Formula3) (a : Assignment 3)
    (h :
      channel37RotorReadout64 r schedule init φ = .verifiedSat a) :
    CNFSatisfied a (toFormula φ) := by
  exact step64_verified_answer_sound
    (rho := fun _ => rotorStateAt64 r schedule init)
    (decodeState := decodeRotorState r)
    (f := toFormula φ) a h

/-- A rejected rotor candidate remains notEstablished; the readout never
    converts verifier rejection into an UNSAT claim. -/
theorem channel37RotorReadout64_rejected_is_notEstablished {Pop : Type}
    (r : ParameterizedNewtonRotor Pop)
    (schedule : Fin 64 → Channel37Input) (init : Pop)
    (φ : Formula3)
    (hRejected :
      checkWitness (toFormula φ)
        (toAssignment (readout64 r schedule init)) = false) :
    channel37RotorReadout64 r schedule init φ = .notEstablished := by
  have hRejected' :
      checkWitness (toFormula φ)
        (toAssignment (r.decode (runRotor64 r schedule init))) = false := by
    simpa [readout64] using hRejected
  simp [channel37RotorReadout64, readoutAt64, readoutStep,
    decodeRotorState, rotorStateAt64, verifyCandidate, hRejected']

#print axioms channel37RotorReadout64_uses_actual_decode
#print axioms channel37RotorReadout64_accepts_decoded_candidate
#print axioms channel37RotorReadout64_sound

end RotorReadout64
end SAT
end Complexity
end M311
