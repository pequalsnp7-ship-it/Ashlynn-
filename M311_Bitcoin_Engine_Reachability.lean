import M311_Bitcoin_Entry11_Frequency_IHO_SEB

namespace M311
namespace Bitcoin
namespace EngineReachability

open M311.Bitcoin.Entry11

/-!
# Engine-to-consensus reachability: explicit proof boundary

This module closes a logical gap in the earlier Bitcoin controller bridge.
Channel 37/IHO/SEB admissibility is a controller-state property. It does not,
by itself, produce a header or imply that SHA-256d(header) meets a target.

The next theorem is a kernel-checkable countermodel to that invalid
implication. It prevents controller calibration from being reported as a
Bitcoin proof-of-work hit.

The actual M-311 population transition and its connection to the header bytes
remain explicit, unproved integration obligations. No winning header, digest,
or nonce is assumed here.
-/

/-- A concrete controller state satisfying the current Entry 11 constraints. -/
def calibratedController : FrequencyState :=
  { frequency := channelStart
    mode := .low
    multiplier := multiplierLow
    cycle := 59
    ihoIndex := ihoReference }

/-- The calibrated controller is admissible under the current exact constants. -/
theorem calibratedController_admissible :
    EntryAdmissible calibratedController := by
  constructor
  · constructor
    · rfl
    · norm_num [calibratedController, modeMultiplier, multiplierLow]
  · constructor
    · norm_num [calibratedController, ihoLower, ihoReference]
    · norm_num [calibratedController, ihoUpper, ihoReference]

/-- Controller admissibility does not imply a consensus hit. -/
theorem controller_admissibility_does_not_imply_pow :
    ∃ (header : Header) (hashAsInteger : Header → ℕ) (target : Target),
      EntryAdmissible calibratedController ∧
      ¬ SHA256dMeetsTarget hashAsInteger target header := by
  refine ⟨fun _ => 0, fun _ => 1, 0, calibratedController_admissible, ?_⟩
  norm_num [SHA256dMeetsTarget]

/-- Full engine state: the controller and the exact 80-byte header are both
represented. The population state must be added from the source-backed M-311
transition implementation before a reachability theorem can be claimed. -/
structure EngineState where
  controller : FrequencyState
  header : Header

/-- A transition relation is the missing engine-specific mathematical object.
It must be defined by the actual M-311 update, not chosen after seeing a hit. -/
def Reaches (step : EngineState → EngineState) :
    EngineState → EngineState → Prop :=
  Relation.TransGen (fun a b => b = step a)

/-- Reachability alone is not a proof-of-work hit; the exact digest predicate
must be independently established for the reached header. -/
def ReachedConsensusHit
    (hashAsInteger : Header → ℕ) (target : Target)
    (step : EngineState → EngineState) (initial final : EngineState) : Prop :=
  Reaches step initial final ∧
  SHA256dMeetsTarget hashAsInteger target final.header

/-- The only valid bridge theorem at this stage: it exposes, rather than hides,
the two premises still required—an actual M-311 reachability proof and an
independent exact target check. -/
theorem reached_hit_has_independent_pow_certificate
    {hashAsInteger : Header → ℕ} {target : Target}
    {step : EngineState → EngineState} {initial final : EngineState}
    (h : ReachedConsensusHit hashAsInteger target step initial final) :
    SHA256dMeetsTarget hashAsInteger target final.header :=
  h.2

end EngineReachability
end Bitcoin
end M311
