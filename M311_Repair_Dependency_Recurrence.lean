import M311_Bounded_Triple_Resonance

/-!
# Formula-derived repair-dependency recurrence (regression scope)

The recurrence repeatedly selects the first currently false clause and
flips the variable of that clause's final literal. Re-evaluation exposes
newly false clauses, so a repair can induce a dependency chain.

This is an explicit deterministic experiment, not a universal SAT algorithm.
The final-literal policy is intentionally fixed and may cycle, stop at a
positive-energy state, or fail on other formulas. The fuel is an external
bound; this file proves only the named finite regressions below. In
particular, it does not prove a polynomial bound in general or use a hidden
satisfying assignment.
-/

namespace M311
namespace Complexity
namespace SAT
namespace RepairDependency

open M311.CoupledPopulation
open M311.Complexity.SAT.GlobalReachabilityAudit

/-- Flip exactly one Boolean variable, preserving all other coordinates. -/
def flipVariable {n : ℕ} (a : Assignment n) (v : Fin n) : Assignment n :=
  fun i => if i = v then !(a i) else a i

/-- One deterministic repair event: find the first false clause, then flip
the variable of its final literal. Empty clauses and already-satisfied
formulas produce a self-loop. -/
def repairStep {n : ℕ} (a : Assignment n) (f : CNF n) : Assignment n :=
  match f.find? (fun c => !(evalClause a c)) with
  | none => a
  | some c =>
      match c.getLast? with
      | none => a
      | some l => flipVariable a l.varIndex

/-- Fuel-bounded recurrence. Every step re-evaluates the whole CNF, so
secondary violated clauses become explicit repair dependencies. -/
def repairRun {n : ℕ} : Nat → Assignment n → CNF n → Assignment n
  | 0, a, _ => a
  | fuel + 1, a, f => repairRun fuel (repairStep a f) f

/-- The one-bit trap from the global reachability obstruction. -/
theorem one_bit_trap_repaired_by_dependency_chain :
    evalCNF (repairRun 3 stationaryAssignment witnessFormula)
      witnessFormula = true := by
  decide

/-- The pair-stationary positive-energy assignment is also repaired by
re-evaluating the formula after each induced flip. -/
theorem pair_trap_repaired_by_dependency_chain :
    evalCNF (repairRun 3
      TripleResonanceRegression.pairStationaryAssignment witnessFormula)
      witnessFormula = true := by
  decide

/-- The triple-resonance regression starts from the same pair-stationary
assignment; the recurrence reaches the independently checked satisfying
state without being given that witness as input. -/
theorem triple_trap_repaired_by_dependency_chain :
    repairRun 3
      TripleResonanceRegression.pairStationaryAssignment witnessFormula =
        satisfyingAssignment := by
  decide

/-- Regression ledger: the original one-bit and pair controllers are
stationary at their respective positive-energy states, while this
formula-derived recurrence reaches zero energy on both states. -/
theorem one_bit_and_pair_trap_regression :
    exactCoupledStep stationaryPopulation witnessFormula =
        stationaryPopulation ∧
    pairStationary TripleResonanceRegression.pairStationaryPopulation
        witnessFormula ∧
    evalCNF (repairRun 3 stationaryAssignment witnessFormula)
        witnessFormula = true ∧
    evalCNF (repairRun 3
      TripleResonanceRegression.pairStationaryAssignment witnessFormula)
      witnessFormula = true := by
  exact ⟨exact_controller_fixed_point,
    TripleResonanceRegression.pair_stationary_positive_energy.1,
    one_bit_trap_repaired_by_dependency_chain,
    pair_trap_repaired_by_dependency_chain⟩

end RepairDependency
end SAT
end Complexity
end M311
