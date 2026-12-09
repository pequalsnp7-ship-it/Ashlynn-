import M311_Bitcoin_Boolean_State

/-!
# Ashlynn NSIS / M-311 scalable Boolean population

A compressed/indexed logical population of 77 trillion candidate states is
scheduled across 1..1000 physical agents. Each logical state owns a 640-bit
Bitcoin header and an IHO/SEB controller state.

This is a mathematical scheduling and transition specification. It does not
instantiate 77 trillion OS processes, prove an efficient physical realization,
increase SHA-256d success probability, or establish polynomial-time mining.
Consensus remains the independent SHA-256d target predicate in BooleanState.
-/

namespace M311
namespace Bitcoin
namespace Population

open BooleanState
open Entry11

/-- Maximum number of physical workers/agents. -/
def maxPhysicalAgents : Nat := 1000

/-- Logical state-space capacity: 77 trillion addressable logical agents. -/
def logicalAgentCount : Nat := 77_000_000_000_000

/-- An identifier for one logical candidate state. -/
abbrev LogicalAgent := Fin logicalAgentCount

/-- Physical worker identifiers are parameterized by the active worker count. -/
abbrev PhysicalAgent (n : Nat) := Fin n

/-- A logical agent is assigned deterministically to a physical agent. -/
def physicalOwner (physicalCount : Nat)
    (hpos : 0 < physicalCount) (i : LogicalAgent) :
    PhysicalAgent physicalCount :=
  ⟨i.val % physicalCount, Nat.mod_lt _ hpos⟩

/-- A physical deployment is valid when it uses 1 through 1000 workers. -/
def ValidPhysicalCount (n : Nat) : Prop :=
  1 ≤ n ∧ n ≤ maxPhysicalAgents

theorem physicalOwner_bounded
    (n : Nat) (h : ValidPhysicalCount n) (i : LogicalAgent) :
    (physicalOwner n (by omega) i).val < n :=
  (physicalOwner n (by omega) i).isLt

/-- Number of logical states is exactly the specified 77-trillion capacity. -/
theorem logical_population_cardinality :
    Fintype.card LogicalAgent = 77_000_000_000_000 := by
  simp [LogicalAgent, logicalAgentCount]

/-- One logical candidate state: 640 Boolean header bits plus IHO/SEB state. -/
abbrev LogicalCandidate := CandidateState

/-- Population state. The member function is a compressed representation:
    no array of 77 trillion in-memory objects is required by the specification. -/
structure PopulationState where
  physicalCount : Nat
  physicalCountValid : ValidPhysicalCount physicalCount
  epoch : Nat
  member : LogicalAgent → LogicalCandidate

/-- Boolean mask mutation: selected header bits are toggled, others retained. -/
def applyMask (header : HeaderBits) (mask : HeaderBits) : HeaderBits :=
  fun bit => if mask bit then !(header bit) else header bit

/-- Applying the same Boolean mask twice restores the exact header. -/
theorem applyMask_involutive (header mask : HeaderBits) :
    applyMask (applyMask header mask) mask = header := by
  funext bit
  simp [applyMask]
  cases mask bit <;> simp

/-- Candidate mutation changes only the header; controller data is preserved. -/
def mutateCandidate (candidate : LogicalCandidate)
    (mask : HeaderBits) : LogicalCandidate :=
  { candidate with header := applyMask candidate.header mask }

theorem mutateCandidate_controller
    (candidate : LogicalCandidate) (mask : HeaderBits) :
    (mutateCandidate candidate mask).controller = candidate.controller := rfl

theorem mutateCandidate_mask_involutive
    (candidate : LogicalCandidate) (mask : HeaderBits) :
    mutateCandidate (mutateCandidate candidate mask) mask = candidate := by
  cases candidate with
  | mk header controller =>
      simp [mutateCandidate, applyMask_involutive]

/-- Explicit next controller state using the existing Channel 37 / SEB rule.
    Frequency and IHO values are supplied by the population transition policy. -/
def advanceController (s : FrequencyState)
    (nextFrequency nextIho : ℚ) : FrequencyState :=
  { frequency := nextFrequency
    mode := nextMode s.mode nextFrequency
    multiplier := modeMultiplier (nextMode s.mode nextFrequency)
    cycle := s.cycle + 1
    ihoIndex := nextIho }

/-- Controller update satisfies the existing SEB transition relation whenever
    the proposed next frequency and IHO value are admissible. -/
theorem advanceController_is_SEBTransition
    (s : FrequencyState) (f q : ℚ)
    (hf : FrequencyAdmissible (advanceController s f q))
    (hq : IHOAdmissible (advanceController s f q)) :
    SEBTransition s (advanceController s f q) := by
  constructor
  · simp [advanceController]
  · constructor
    · exact hf
    · constructor
      · rfl
      · exact hq

/-- Advance one logical candidate: deterministic mask update plus SEB controller
    transition to the supplied next frequency/IHO coordinates. -/
def advanceCandidate (candidate : LogicalCandidate)
    (mask : HeaderBits) (nextFrequency nextIho : ℚ) :
    LogicalCandidate :=
  { header := applyMask candidate.header mask
    controller := advanceController candidate.controller nextFrequency nextIho }

/-- Population-wide synchronous transition. Each logical agent has its own
    mask and next controller coordinates. -/
def advancePopulation (p : PopulationState)
    (masks : LogicalAgent → HeaderBits)
    (nextFrequency nextIho : LogicalAgent → ℚ) :
    PopulationState :=
  { p with
    epoch := p.epoch + 1
    member := fun i =>
      advanceCandidate (p.member i) (masks i)
        (nextFrequency i) (nextIho i) }

/-- Every synchronous population transition advances the epoch exactly once. -/
theorem advancePopulation_epoch
    (p : PopulationState)
    (masks : LogicalAgent → HeaderBits)
    (nextFrequency nextIho : LogicalAgent → ℚ) :
    (advancePopulation p masks nextFrequency nextIho).epoch = p.epoch + 1 := rfl

/-- Population transitions preserve the physical worker-count bounds. -/
theorem advancePopulation_physical_bounds
    (p : PopulationState)
    (masks : LogicalAgent → HeaderBits)
    (nextFrequency nextIho : LogicalAgent → ℚ) :
    ValidPhysicalCount
      (advancePopulation p masks nextFrequency nextIho).physicalCount :=
  p.physicalCountValid

/-- The logical address space is unchanged by every population transition. -/
theorem advancePopulation_logical_cardinality
    (p : PopulationState)
    (masks : LogicalAgent → HeaderBits)
    (nextFrequency nextIho : LogicalAgent → ℚ) :
    Fintype.card LogicalAgent = 77_000_000_000_000 :=
  logical_population_cardinality

/-- Every agent's candidate header is updated by its own deterministic mask. -/
theorem advancePopulation_header
    (p : PopulationState)
    (masks : LogicalAgent → HeaderBits)
    (nextFrequency nextIho : LogicalAgent → ℚ)
    (i : LogicalAgent) :
    ((advancePopulation p masks nextFrequency nextIho).member i).header =
      applyMask (p.member i).header (masks i) := rfl

/-- Every agent's controller follows the existing SEB transition rule. -/
theorem advancePopulation_controller
    (p : PopulationState)
    (masks : LogicalAgent → HeaderBits)
    (nextFrequency nextIho : LogicalAgent → ℚ)
    (i : LogicalAgent) :
    ((advancePopulation p masks nextFrequency nextIho).member i).controller =
      advanceController (p.member i).controller
        (nextFrequency i) (nextIho i) := rfl

/-- Conditional per-agent invariant: admissible next frequency/IHO values
    produce an SEB transition for that logical agent. -/
theorem advancePopulation_agent_SEB
    (p : PopulationState)
    (masks : LogicalAgent → HeaderBits)
    (nextFrequency nextIho : LogicalAgent → ℚ)
    (i : LogicalAgent)
    (hf : FrequencyAdmissible
      (advanceController (p.member i).controller
        (nextFrequency i) (nextIho i)))
    (hq : IHOAdmissible
      (advanceController (p.member i).controller
        (nextFrequency i) (nextIho i))) :
    SEBTransition (p.member i).controller
      ((advancePopulation p masks nextFrequency nextIho).member i).controller := by
  rw [advancePopulation_controller]
  exact advanceController_is_SEBTransition
    (p.member i).controller (nextFrequency i) (nextIho i) hf hq

/-- Logical agents are distributed by a deterministic modulo schedule.
    This theorem states the scheduler's range guarantee. -/
theorem scheduler_range
    (n : Nat) (hn : ValidPhysicalCount n) (i : LogicalAgent) :
    (physicalOwner n (by omega) i).val < n :=
  (physicalOwner n (by omega) i).isLt

/-- The physical deployment limit is a fixed finite bound. -/
theorem physical_agent_limit :
    maxPhysicalAgents = 1000 := rfl

end Population
end Bitcoin
end M311
