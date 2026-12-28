import Mathlib
import M311_SAT_Rotor_Bridge_Channel37

/-!
# Ashlynn NSIS execution invariants

This module ports the recovered Run-41 deterministic innovation contract.
It proves coordinate-wise probing and forced-bit preservation without
introducing any proof-worker count into the SAT state or transition model.
It does not claim that coordinate probes enumerate the Boolean cube or that
they guarantee a satisfying assignment.
-/

namespace M311
namespace Complexity
namespace SAT
namespace NSISExecution

/-- Coordinate-wise crossover: true chooses the right parent. -/
def crossover {n : Nat} (left right mask : Fin n → Bool) : Fin n → Bool :=
  fun i => if mask i then right i else left i

/-- Project a Boolean vector onto the fixed variables. -/
def enforce {n : Nat} (fixed : Fin n → Option Bool)
    (bits : Fin n → Bool) : Fin n → Bool :=
  fun i => match fixed i with
    | some value => value
    | none => bits i

/-- Mutation followed by fixed-variable projection. -/
def mutateAssignment {n : Nat} (fixed : Fin n → Option Bool)
    (bits flipMask : Fin n → Bool) : Fin n → Bool :=
  fun i => match fixed i with
    | some value => value
    | none => if flipMask i then !(bits i) else bits i

/-- Exact Boolean recombination and mutation for fixed operator outcomes. -/
def assignmentTransition {n : Nat}
    (left right crossMask mutationMask : Fin n → Bool)
    (fixed : Fin n → Option Bool) : Fin n → Bool :=
  mutateAssignment fixed (enforce fixed (crossover left right crossMask))
    mutationMask

theorem assignmentTransition_preserves_forced {n : Nat}
    (left right crossMask mutationMask : Fin n → Bool)
    (fixed : Fin n → Option Bool) (i : Fin n) (value : Bool)
    (hfixed : fixed i = some value) :
    assignmentTransition left right crossMask mutationMask fixed i = value := by
  simp [assignmentTransition, mutateAssignment, enforce, hfixed]

/-- Cyclic index among d ordered free coordinates. -/
def scheduledIndex (d : Nat) (hd : 0 < d) (generation : Nat) : Fin d :=
  ⟨generation % d, Nat.mod_lt generation hd⟩

theorem every_free_index_is_scheduled
    (d : Nat) (hd : 0 < d) (i : Fin d) :
    ∃ generation : Nat, generation < d ∧ scheduledIndex d hd generation = i := by
  refine ⟨i.val, i.isLt, ?_⟩
  apply Fin.ext
  simp [scheduledIndex, Nat.mod_eq_of_lt i.isLt]

def scheduledCoordinate {d n : Nat} (free : Fin d → Fin n)
    (hd : 0 < d) (generation : Nat) : Fin n :=
  free (scheduledIndex d hd generation)

theorem every_free_coordinate_is_scheduled
    {d n : Nat} (free : Fin d → Fin n) (hd : 0 < d)
    (i : Fin d) :
    ∃ generation : Nat, generation < d ∧
      scheduledCoordinate free hd generation = free i := by
  obtain ⟨g, hg, hidx⟩ := every_free_index_is_scheduled d hd i
  exact ⟨g, hg, by simp [scheduledCoordinate, hidx]⟩

/-- Deterministic innovation flips exactly one scheduled Boolean coordinate. -/
def probeAssignment {n : Nat} (bits : Fin n → Bool) (coordinate : Fin n) :
    Fin n → Bool :=
  fun j => if j = coordinate then !(bits j) else bits j

theorem probe_changes_scheduled_bit
    {n : Nat} (bits : Fin n → Bool) (coordinate : Fin n) :
    probeAssignment bits coordinate coordinate ≠ bits coordinate := by
  cases h : bits coordinate <;> simp [probeAssignment, h]

theorem probe_preserves_other_bits
    {n : Nat} (bits : Fin n → Bool) (coordinate j : Fin n)
    (h : j ≠ coordinate) :
    probeAssignment bits coordinate j = bits j := by
  simp [probeAssignment, h]

/-- Run-41 composition: the deterministic probe follows crossover/mutation. -/
def assignmentTransitionWithInnovation {n d : Nat}
    (left right crossMask mutationMask : Fin n → Bool)
    (fixed : Fin n → Option Bool) (free : Fin d → Fin n)
    (hd : 0 < d) (generation : Nat) : Fin n → Bool :=
  probeAssignment
    (assignmentTransition left right crossMask mutationMask fixed)
    (scheduledCoordinate free hd generation)

theorem integrated_innovation_flips_scheduled_coordinate {n d : Nat}
    (left right crossMask mutationMask : Fin n → Bool)
    (fixed : Fin n → Option Bool) (free : Fin d → Fin n)
    (hd : 0 < d) (generation : Nat) :
    assignmentTransitionWithInnovation left right crossMask mutationMask
      fixed free hd generation
      (scheduledCoordinate free hd generation) ≠
    assignmentTransition left right crossMask mutationMask fixed
      (scheduledCoordinate free hd generation) := by
  exact probe_changes_scheduled_bit _ _

theorem integrated_innovation_preserves_other_coordinates {n d : Nat}
    (left right crossMask mutationMask : Fin n → Bool)
    (fixed : Fin n → Option Bool) (free : Fin d → Fin n)
    (hd : 0 < d) (generation : Nat) (j : Fin n)
    (h : j ≠ scheduledCoordinate free hd generation) :
    assignmentTransitionWithInnovation left right crossMask mutationMask
      fixed free hd generation j =
    assignmentTransition left right crossMask mutationMask fixed j := by
  exact probe_preserves_other_bits _ _ _ h

theorem integrated_innovation_preserves_fixed_coordinates {n d : Nat}
    (left right crossMask mutationMask : Fin n → Bool)
    (fixed : Fin n → Option Bool) (free : Fin d → Fin n)
    (hd : 0 < d) (generation : Nat) (j : Fin n) (value : Bool)
    (hfixed : fixed j = some value)
    (hfree : ∀ i, fixed (free i) = none) :
    assignmentTransitionWithInnovation left right crossMask mutationMask
      fixed free hd generation j =
    assignmentTransition left right crossMask mutationMask fixed j := by
  apply integrated_innovation_preserves_other_coordinates
  intro heq
  have hnone : fixed (scheduledCoordinate free hd generation) = none := by
    simp [scheduledCoordinate, hfree]
  rw [← heq, hfixed] at hnone
  contradiction

#print axioms logical_lane_partition_exact
#print axioms lane_block_has_exact_size
#print axioms last_lane_ends_at_namespace_limit
#print axioms M311.Complexity.SAT.NSISExecution.hundred_lane_partition_exact
#print axioms every_logical_agent_has_a_lane
#print axioms assignmentTransition_preserves_forced
#print axioms every_free_coordinate_is_scheduled
#print axioms integrated_innovation_flips_scheduled_coordinate
#print axioms integrated_innovation_preserves_fixed_coordinates

end NSISExecution
end SAT
end Complexity
end M311
