import M311_Unified_Boolean_Plucker_IHO_SEB

/-!
# Adversarial regression: the current unified transition cannot create candidates

This is a deliberately small SAT instance. The formula is satisfiable, but
the unified transition filters the existing candidate set and never generates
a new assignment. Starting from the empty population therefore remains empty.
This refutes universal witness reachability for that transition as currently
defined; it does not refute a future M-311 transition with a genuine
formula-derived generation mechanism.
-/

namespace M311
namespace Unified

open M311.Complexity.SAT
open M311.Encoding

/-- The single positive literal for Boolean variable zero. -/
def emptyPopLit : Literal 8 :=
  ⟨⟨0, by omega⟩, true⟩

/-- A one-clause formula requiring variable zero to be true. -/
def emptyPopFormula : CNF 8 :=
  [[emptyPopLit]]

/-- A concrete satisfying assignment for the formula. -/
def emptyPopWitness : Assignment 8 :=
  fun i => decide (i.val = 0)

/-- The independent verifier accepts the concrete witness. -/
theorem emptyPopFormula_is_sat :
    IsSAT emptyPopFormula := by
  refine ⟨emptyPopWitness, ?_⟩
  norm_num [checkWitness, evalCNF, evalClause, evalLiteral,
    emptyPopFormula, emptyPopLit, emptyPopWitness]

/-- A valid calibrated controller code; its value is immaterial to candidates. -/
def emptyPopFrequency : FrequencyIHOCode :=
  { frequencyTick := 144000
    mode := .low
    cycle := 0
    ihoTick := 42000 }

/-- Empty candidate population with an otherwise well-formed controller state. -/
def emptyPopState : State :=
  { candidates := ∅
    frequency := emptyPopFrequency }

/-- The existing unified transition cannot create a candidate from empty. -/
theorem unified_step_keeps_empty_population :
    (step emptyPopFormula emptyPopState).candidates = ∅ := by
  simp [step, emptyPopState]

/-- Despite satisfiability, no verified witness is reachable after one step
of the current filter-only transition from the empty population. -/
theorem unified_step_has_no_witness_from_empty :
    ¬ ∃ a ∈ (step emptyPopFormula emptyPopState).candidates,
        checkWitness emptyPopFormula a = true := by
  rw [unified_step_keeps_empty_population]
  simp

end Unified
end M311
