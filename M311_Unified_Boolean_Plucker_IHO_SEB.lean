import M311_SAT_Witness_Verifier
import M311_Frequency_Plucker_Encoding
import M311_Integer_SEB_Plucker_Population

/-!
# Unified Boolean–M311–Pluecker–IHO–SEB population bridge

This module connects the existing formal layers in one typed state and one
transition. The Pluecker payload is a derived six-coordinate geometric
projection of each 8-bit Boolean assignment; it is NOT claimed to be a
lossless encoding of an arbitrary-length SAT assignment. The original Boolean
assignment remains present and is what the independent verifier checks.
-/ 

namespace M311
namespace Unified

open M311.Complexity.SAT
open M311.Encoding
open M311.Geometry
open M311.Bitcoin.Entry11

/-- Boolean bit represented as the canonical residue 0 or 1. -/
def boolResidue (b : Bool) : M311Residue :=
  if b then 1 else 0

/-- First four Boolean variables, embedded as a vector over the M-311 ring. -/
def assignmentLeft (a : Assignment 8) : Vec4 M311Residue :=
  fun i => boolResidue (a ⟨i.val, by omega⟩)

/-- Last four Boolean variables, embedded as a second vector. -/
def assignmentRight (a : Assignment 8) : Vec4 M311Residue :=
  fun i => boolResidue (a ⟨i.val + 4, by omega⟩)

/-- Six explicit Pluecker minors derived from the Boolean assignment. -/
def assignmentPlucker (a : Assignment 8) : PluckerCode M311Residue :=
  packPlucker (pluckerEncode (assignmentLeft a) (assignmentRight a))

/-- The Boolean-to-Pluecker projection always lies on the Klein quadric. -/
theorem boolean_projection_satisfies_klein (a : Assignment 8) :
    PluckerCodeKlein (assignmentPlucker a) := by
  exact packed_wedge_satisfies_klein (assignmentLeft a) (assignmentRight a)

/-- Unified population state: original Boolean candidates plus exact
fixed-point frequency/IHO state. Geometry is derived from each candidate. -/
structure State where
  candidates : Finset (Assignment 8)
  frequency : FrequencyIHOCode
  deriving DecidableEq

/-- Initial population consists of all 8-variable Boolean assignments. -/
def initialState (frequency : FrequencyIHOCode) : State :=
  { candidates := Finset.univ, frequency := frequency }

/-- Independent Boolean witness selection, coupled to one integer SEB tick. -/
def step (f : CNF 8) (s : State) : State :=
  { candidates := s.candidates.filter (fun a => checkWitness f a)
    frequency := integerSEBStep s.frequency }

/-- Exact population membership contract for the unified transition. -/
theorem step_membership (f : CNF 8) (s : State) (a : Assignment 8) :
    a ∈ (step f s).candidates ↔
      a ∈ s.candidates ∧ checkWitness f a = true := by
  simp [step]

/-- Every survivor is independently verified against the original CNF. -/
theorem step_survivors_verified (f : CNF 8) (s : State)
    (a : Assignment 8) (h : a ∈ (step f s).candidates) :
    a ∈ s.candidates ∧ CNFSatisfied a f := by
  have hm := (step_membership f s a).mp h
  exact ⟨hm.1, witness_checker_sound f a hm.2⟩

/-- A verified witness in the population survives the verifier-selection step. -/
theorem step_preserves_existing_witness (f : CNF 8) (s : State)
    (h : ∃ a ∈ s.candidates, checkWitness f a = true) :
    ∃ a ∈ (step f s).candidates, checkWitness f a = true := by
  rcases h with ⟨a, ha, hv⟩
  exact ⟨a, (step_membership f s a).mpr ⟨ha, hv⟩, hv⟩

/-- The frequency/IHO component makes the exact integer SEB transition
specified by the rational Channel 37 controller. -/
theorem step_frequency_is_SEBTransition (s : State)
    (h : FrequencyIHOCodeAdmissible s.frequency) :
    SEBTransition (decodeFrequencyIHO s.frequency)
      (decodeFrequencyIHO (step (n := 8) (f := []) s).frequency) := by
  simpa [step] using decode_integerSEBStep_is_SEBTransition s.frequency h

/-- The coupled population's frequency cycle advances strictly. -/
theorem step_cycle_advances (f : CNF 8) (s : State) :
    s.frequency.cycle < (step f s).frequency.cycle := by
  exact integerSEBStep_strict_cycle s.frequency

/-- Every current Boolean candidate has a concrete M-311 Pluecker projection
and that projection satisfies the Klein relation. -/
theorem every_candidate_has_klein_projection (s : State) :
    ∀ a ∈ s.candidates, PluckerCodeKlein (assignmentPlucker a) := by
  intro a _ha
  exact boolean_projection_satisfies_klein a

/-- The population transition preserves the derived Pluecker/Klein property
for every survivor, because the original Boolean assignment is retained. -/
theorem step_preserves_klein_projection (f : CNF 8) (s : State) :
    ∀ a ∈ (step f s).candidates,
      PluckerCodeKlein (assignmentPlucker a) := by
  intro a _ha
  exact boolean_projection_satisfies_klein a

/-- Unified invariant: every population member has a valid Pluecker projection,
and the controller code is inside its calibrated frequency/IHO region. -/
def UnifiedInvariant (s : State) : Prop :=
  (∀ a ∈ s.candidates, PluckerCodeKlein (assignmentPlucker a)) ∧
  FrequencyIHOCodeAdmissible s.frequency

/-- One-step invariant preservation, with the calibrated input-state
condition made explicit. -/
theorem step_preserves_unified_invariant (f : CNF 8) (s : State)
    (h : UnifiedInvariant s) :
    UnifiedInvariant (step f s) := by
  constructor
  · exact step_preserves_klein_projection f s
  · -- integerSEBStep preserves frequency and IHO ticks.
    rcases h.2 with ⟨hf, hiLo, hiHi⟩
    exact ⟨hf, hiLo, hiHi⟩

/-- The Boolean verifier is the acceptance authority; Pluecker and resonance
data are auxiliary structure and cannot override a failed Boolean check. -/
theorem acceptance_requires_boolean_verification
    (f : CNF 8) (s : State) (a : Assignment 8)
    (ha : a ∈ (step f s).candidates) :
    checkWitness f a = true :=
  (step_membership f s a).mp ha |>.2

end Unified
end M311
