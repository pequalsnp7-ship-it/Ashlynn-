import M311_Bitcoin_SHA256d
import M311_Bitcoin_Header_Boolean_Bridge

/-!
# Ashlynn NSIS / M-311 to Bitcoin Boolean-state bridge

This module makes the controller transition and the exact serialized Bitcoin
header inhabit the same candidate state used by the executable SHA-256d
checker. A transition may update the NSIS/SEB controller and roll the nonce;
the first 76 serialized bytes remain invariant under nonce rolling.

This is a correctness/composition bridge. It does not claim that the controller
reduces SHA-256d work, finds a target-valid header, or has polynomial mining
cost. Those claims require separate theorems and measurements.
-/

namespace M311
namespace Bitcoin
namespace NSISTransitionBridge

open BooleanState
open HeaderModel
open HeaderBooleanBridge
open Entry11
open SHA256d

/-- A Bitcoin search state couples the exact Boolean header with the
    Ashlynn NSIS Entry-11 frequency/IHO/SEB controller state. -/
abbrev M311BitcoinState := BooleanState.CandidateState

/-- Encode a structured 80-byte header and attach its M-311 controller state. -/
def encodeState (header : HeaderFields) (controller : FrequencyState) :
    M311BitcoinState :=
  { header := HeaderBooleanBridge.serializeBits header
    controller := controller }

/-- One formal M-311 transition: preserve the structured header while the
    SEB controller moves according to its exact hysteresis relation. -/
def ControllerStep (before after : M311BitcoinState) : Prop :=
  SEBTransition before.controller after.controller ∧
  before.header = after.header

/-- The controller portion of a composed transition is admissible after the
    step, by the SEB preservation theorem. -/
theorem controller_admissible_after_step
    {before after : M311BitcoinState}
    (hstep : ControllerStep before after) :
    EntryAdmissible after.controller := by
  exact seb_preserves_entry_admissible hstep.1

/-- The actual executable SHA-256d checker is the candidate evaluator used
    after the M-311 transition; no alternate or placeholder hash is introduced. -/
def evaluateAfterStep (target : Nat) (before after : M311BitcoinState) : Bool :=
  SHA256d.evalBitcoinCandidate target after

/-- Exact composition contract: after a valid controller step, acceptance is
    equivalent to the real executable SHA-256d digest satisfying the target.
    The controller conjunct is discharged by the SEB transition invariant. -/
theorem evaluate_after_step_iff_pow
    {before after : M311BitcoinState} (target : Nat)
    (hstep : ControllerStep before after) :
    evaluateAfterStep target before after = true ↔
      digestValue (SHA256d.sha256dBits after.header) ≤ target := by
  rw [evaluateAfterStep, SHA256d.evalBitcoinCandidate_correct]
  simp [CandidateValid, controller_admissible_after_step hstep]

/-- Structured-header encoding is the state header consumed by the evaluator. -/
theorem encoded_header_is_serialized_bits
    (header : HeaderFields) (controller : FrequencyState) :
    (encodeState header controller).header =
      HeaderBooleanBridge.serializeBits header := by
  rfl

/-- Nonce rolling preserves the non-nonce Boolean prefix supplied to M-311. -/
theorem nonce_roll_preserves_m311_prefix
    (header : HeaderFields) (nonce : Nonce) (i : Fin 640)
    (hi : i.val < 608) :
    HeaderBooleanBridge.serializeBits (withNonce header nonce) i =
      HeaderBooleanBridge.serializeBits header i := by
  exact HeaderBooleanBridge.nonce_roll_preserves_first_608_bits
    header nonce i hi

end NSISTransitionBridge
end Bitcoin
end M311
