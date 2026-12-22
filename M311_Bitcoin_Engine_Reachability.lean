import M311_Bitcoin_Entry11_Frequency_IHO_SEB
import M311_Bitcoin_Population_SHA256_Bridge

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
    ihoIndex := 87 / 20 }

/-- The calibrated controller is admissible under the current exact constants. -/
theorem calibratedController_admissible :
    EntryAdmissible calibratedController := by
  constructor
  · constructor
    · rfl
    · norm_num [calibratedController, modeMultiplier, multiplierLow]
  · constructor
    · norm_num [calibratedController, ihoLower]
    · norm_num [calibratedController, ihoUpper]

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

namespace PopulationEngine

open BooleanState
open BooleanEncoding
open BlockCertificate
open SHA256
open Population
open PopulationSHA256Bridge

/-- The control inputs to one source-defined synchronous population update.
These are explicit inputs because the complete closed-loop M-311 policy that
derives them from the current state has not yet been recovered. -/
structure TransitionInputs where
  masks : LogicalAgent → HeaderBits
  nextFrequency : LogicalAgent → ℚ
  nextIho : LogicalAgent → ℚ

/-- One deterministic engine step, using the exact population update already
defined in M311_Bitcoin_Scalable_Population.lean. -/
def step (input : TransitionInputs) (state : PopulationState) : PopulationState :=
  advancePopulation state input.masks input.nextFrequency input.nextIho

/-- Repeated population evolution under an explicit sequence of control inputs.
No target information is used to define this orbit. -/
def orbit (inputs : ℕ → TransitionInputs) (initial : PopulationState) :
    ℕ → PopulationState
  | 0 => initial
  | t + 1 => step (inputs t) (orbit inputs initial t)

/-- Every orbit step advances the population epoch exactly once. -/
theorem orbit_epoch_progress
    (inputs : ℕ → TransitionInputs) (initial : PopulationState) (t : ℕ) :
    (orbit inputs initial (t + 1)).epoch =
      (orbit inputs initial t).epoch + 1 := by
  simp [orbit, step, Population.advancePopulation_epoch]

/-- Every logical member's next header is exactly the result of the
source-defined per-member Boolean mask update. -/
theorem orbit_member_header_update
    (inputs : ℕ → TransitionInputs) (initial : PopulationState)
    (t : ℕ) (i : LogicalAgent) :
    (orbit inputs initial (t + 1)).member i |>.header =
      applyMask ((orbit inputs initial t).member i).header
        ((inputs t).masks i) := by
  simp [orbit, step, Population.advancePopulation_header]

/-- Independent mainnet consensus verification of one member at one orbit
state. This recomputes SHA-256d from the serialized 80-byte header and checks
the compact nBits target; it is not the population's tuning score. -/
def independentlyVerifyAgent (state : PopulationState)
    (i : LogicalAgent) : Bool :=
  independentlyCheckMainnetHeader (state.member i).header

/-- A reached engine hit means that an actual orbit state contains a member
whose serialized header passes the independent mainnet SHA-256d check. -/
def ReachedMainnetHit
    (inputs : ℕ → TransitionInputs) (initial : PopulationState) : Prop :=
  ∃ t i, independentlyVerifyAgent (orbit inputs initial t) i = true

/-- Any reported orbit hit carries the exact compact-target and SHA-256d
consensus proposition for the reached member. -/
theorem reachedMainnetHit_sound
    (inputs : ℕ → TransitionInputs) (initial : PopulationState)
    (h : ReachedMainnetHit inputs initial) :
    ∃ t i,
      headerMainnetTargetValid
        (headerFieldsOfBits ((orbit inputs initial t).member i).header) ∧
      sha256dInteger
        (serializeHeader
          (headerFieldsOfBits ((orbit inputs initial t).member i).header)) ≤
        headerExpandedTarget
          (headerFieldsOfBits ((orbit inputs initial t).member i).header) := by
  rcases h with ⟨t, i, hcheck⟩
  exact ⟨t, i,
    (independentlyCheckMainnetHeader_correct
      ((orbit inputs initial t).member i).header).mp hcheck⟩

/-- The orbit specification is explicit about its remaining boundary:
the update is source-backed, but deriving masks/frequency/IHO from the
population state is a separate closed-loop policy theorem. -/
def ClosedLoopPolicy (derive : PopulationState → TransitionInputs) : Prop :=
  ∀ state, derive state =
    { masks := (derive state).masks
      nextFrequency := (derive state).nextFrequency
      nextIho := (derive state).nextIho }

end PopulationEngine

end Bitcoin
end M311
