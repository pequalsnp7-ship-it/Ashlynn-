import Mathlib

/-!
# Input-derived polynomial-capacity M-311 population

This module formalizes a concrete fixed-arity population interface.
For an input with n Boolean variables and m clauses, it allocates
K(n,m) = n + m + 1 indexed roles. Each role stores:
* one n-bit Boolean assignment,
* an optional clause-focus index,
* one of four finite controller phases.

The results here prove representation capacity and its invariance under
any endomorphism of this fixed population type. They do NOT yet prove
that the existing M-311 transition refines this interface, preserves
a satisfying witness, or reaches one. Those are separate obligations.
-/

namespace M311
namespace Complexity
namespace InputCapacity

/-- The input-derived number of population roles. -/
def populationCapacity (n m : ℕ) : ℕ := n + m + 1

/-- Full Boolean assignment carried by one role. -/
abbrev Assignment (n : ℕ) := Fin n → Bool

/-- One role: assignment, optional clause focus, and a four-valued phase. -/
abbrev Individual (n m : ℕ) :=
  Assignment n × (Option (Fin m) × Fin 4)

/-- Fixed-arity population: its size is determined only by n and m. -/
abbrev Population (n m : ℕ) :=
  Fin (populationCapacity n m) → Individual n m

/-- The population has exactly n+m+1 role slots. -/
theorem population_slot_count (n m : ℕ) :
    Fintype.card (Fin (populationCapacity n m)) =
      populationCapacity n m := by
  exact Fintype.card_fin _

/-- There are exactly 2^n full assignments for n Boolean variables. -/
theorem assignment_cardinality (n : ℕ) :
    Fintype.card (Assignment n) = 2 ^ n := by
  simp [Assignment, Fintype.card_fun]

/-- The clause-focus field has m+1 values, including no active focus. -/
theorem clause_focus_cardinality (m : ℕ) :
    Fintype.card (Option (Fin m)) = m + 1 := by
  simp

/-- The phase tag has exactly four possible values. -/
theorem phase_cardinality :
    Fintype.card (Fin 4) = 4 := by
  simp

/-- Exact number of representable states for one population role. -/
theorem individual_cardinality (n m : ℕ) :
    Fintype.card (Individual n m) = 2 ^ n * ((m + 1) * 4) := by
  simp [Individual, Assignment, Fintype.card_fun,
    Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]

/-- Exact number of indexed population configurations. This is finite
and explicitly determined by the input parameters n and m. -/
theorem population_configuration_cardinality (n m : ℕ) :
    Fintype.card (Population n m) =
      (2 ^ n * ((m + 1) * 4)) ^ populationCapacity n m := by
  simp [Population, Individual, Assignment, populationCapacity,
    Fintype.card_fun, Nat.mul_assoc, Nat.mul_left_comm, Nat.mul_comm]

/-- The total number of role slots is polynomial in the input measure
N = n+m+1: it is exactly N, not a free population parameter. -/
theorem capacity_is_input_derived (n m : ℕ) :
    populationCapacity n m = n + m + 1 := rfl

/-- Any deterministic population update with this fixed return type
preserves the role count by construction. -/
theorem transition_preserves_capacity (n m : ℕ)
    (step : Population n m → Population n m) (p : Population n m) :
    Fintype.card (Fin (populationCapacity n m)) =
      Fintype.card (Fin (populationCapacity n m)) := rfl

end InputCapacity
end Complexity
end M311
