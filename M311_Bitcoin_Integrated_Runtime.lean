import M311_Bitcoin_NSIS_Transition_Bridge
import M311_Bitcoin_Entry11_NSIS_Bridge
import M311_Bitcoin_Multivector_Bridge
import M311_Bitcoin_Feedback_Scheduler

/-!
# Ashlynn NSIS / M-311 Bitcoin integrated runtime contract

This root composes the available Bitcoin-specific formal layers:
exact Entry-11 SEB controller state, serialized Boolean header, independent
SHA-256d consensus predicate, indexed logical population, physical lane
ownership, nonce multivector representation, and measured feedback scheduling.

The 77-trillion population is an indexed logical capacity. The nonce domain
for one fixed Bitcoin header remains exactly 2^32. This composition proves
representation and scheduling contracts; it does not prove SHA-256d
acceleration, a polynomial-time mining algorithm, or a universal PoW solution.
-/

namespace M311
namespace Bitcoin
namespace IntegratedRuntime

open Entry11
open Population
open TargetBlind
open BooleanState
open NSISTransitionBridge
open MultivectorBridge
open FeedbackScheduler

/-- One runtime record couples a formal Bitcoin candidate to an indexed
    logical agent and a 32-bit nonce representation. -/
structure RuntimeState (workerCount : Nat)
    (hvalid : Population.ValidPhysicalCount workerCount) where
  candidate : NSISTransitionBridge.M311BitcoinState
  logicalAgent : Population.LogicalAgent
  nonce : TargetBlind.Nonce

/-- Physical lane assigned by the indexed M-311 population contract. -/
def physicalLane {workerCount : Nat}
    {hvalid : Population.ValidPhysicalCount workerCount}
    (s : RuntimeState workerCount hvalid) : Fin workerCount :=
  Population.physicalOwner workerCount (by omega) s.logicalAgent

/-- The 32-coefficient nonce multivector attached to this runtime state. -/
def nonceMultivector {workerCount : Nat}
    {hvalid : Population.ValidPhysicalCount workerCount}
    (s : RuntimeState workerCount hvalid) : Multivector :=
  MultivectorBridge.encodeNonce s.nonce

/-- Feedback-controlled work assignment retains the target-blind nonce owner. -/
def workAssignment {workerCount : Nat}
    (hvalid : Population.ValidPhysicalCount workerCount)
    (s : RuntimeState workerCount hvalid) (sample : ThroughputSample) :
    Fin workerCount × Nat :=
  FeedbackScheduler.assign workerCount (by omega) s.nonce sample

/-- The logical state is assigned to a valid physical lane. -/
theorem physical_lane_bounded {workerCount : Nat}
    (hvalid : Population.ValidPhysicalCount workerCount)
    (s : RuntimeState workerCount hvalid) :
    (physicalLane s).val < workerCount :=
  (physicalLane s).isLt

/-- Every nonce multivector coefficient is Boolean-valued. -/
theorem nonce_multivector_coefficients_are_bits
    {workerCount : Nat}
    {hvalid : Population.ValidPhysicalCount workerCount}
    (s : RuntimeState workerCount hvalid) (blade : Fin 32) :
    nonceMultivector s blade = 0 ∨ nonceMultivector s blade = 1 := by
  exact MultivectorBridge.encoded_coefficient_is_bit s.nonce blade

/-- The feedback scheduler keeps its proved batch bounds. -/
theorem work_assignment_batch_bounds {workerCount : Nat}
    (hvalid : Population.ValidPhysicalCount workerCount)
    (s : RuntimeState workerCount hvalid) (sample : ThroughputSample) :
    64 ≤ (workAssignment hvalid s sample).2 ∧
      (workAssignment hvalid s sample).2 ≤ 65536 := by
  exact FeedbackScheduler.assign_batch_bounds workerCount (by omega)
    s.nonce sample

/-- The indexed logical population retains the declared 77-trillion capacity. -/
theorem logical_population_capacity :
    Fintype.card Population.LogicalAgent = 77_000_000_000_000 :=
  Population.logical_population_cardinality

/-- A controller transition followed by the Bitcoin evaluator is accepted
    exactly when the independent SHA-256d digest meets the target. -/
theorem accepted_after_controller_step
    {before after : NSISTransitionBridge.M311BitcoinState}
    (target : Nat) (hstep : NSISTransitionBridge.ControllerStep before after) :
    NSISTransitionBridge.evaluateAfterStep target before after = true ↔
      BooleanState.digestValue (SHA256d.sha256dBits after.header) ≤ target := by
  exact NSISTransitionBridge.evaluate_after_step_iff_pow target hstep

/-- A Minkowski stage in the Entry-11 NSIS bridge preserves the controller
    attached to the mining state. -/
theorem minkowski_stage_preserves_controller
    (stage : M311.Core.MinkowskiStage)
    (s : Entry11.NSISMiningState) :
    (Entry11.applyMinkowskiStage stage s).controller = s.controller := by
  exact Entry11.controller_preserved_by_minkowski_stage stage s

end IntegratedRuntime
end Bitcoin
end M311
