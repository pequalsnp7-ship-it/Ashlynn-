import Mathlib
import Telemetry.V7.Channel37

namespace Telemetry.V7.Verification

open Telemetry.V7.Channel37

structure Candidate where
  nonce : UInt32
  payload : ByteArray
  deriving DecidableEq

/-- Emission only packages supplied telemetry; it performs no SAT search. -/
def emitCandidate (t : RotorTelemetry) : Candidate :=
  { nonce := t.nonce, payload := ByteArray.empty }

/-- Emit an already-produced nonce together with an explicitly supplied payload. -/
def emitCandidateWithPayload
    (t : RotorTelemetry) (payload : ByteArray) : Candidate :=
  { nonce := t.nonce, payload := payload }

theorem emitted_candidate_payload
    (t : RotorTelemetry) (payload : ByteArray) :
    (emitCandidateWithPayload t payload).payload = payload := by
  rfl

theorem emitted_candidate_payload_nonce
    (t : RotorTelemetry) (payload : ByteArray) :
    (emitCandidateWithPayload t payload).nonce = t.nonce := by
  rfl

/-- Contract for an independently implemented candidate checker. -/
structure IndependentChecker where
  ValidWitness : Candidate → Prop
  checkCandidate : Candidate → Bool
  sound : ∀ c, checkCandidate c = true → ValidWitness c

theorem independent_check_bridge
    (checker : IndependentChecker)
    (c : Candidate)
    (h : checker.checkCandidate c = true) :
    checker.ValidWitness c :=
  checker.sound c h

theorem emitted_candidate_nonce (t : RotorTelemetry) :
    (emitCandidate t).nonce = t.nonce := by
  rfl

#print axioms independent_check_bridge
#print axioms emitted_candidate_nonce

end Telemetry.V7.Verification
