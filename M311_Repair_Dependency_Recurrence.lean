import M311_Bounded_Triple_Resonance

/-!
# Formula-derived repair-dependency recurrence (finite regression scope)

For each violated clause, evaluate every literal repair against the whole
CNF and choose a flip minimizing the resulting number of violated clauses.
Ties are resolved toward the later literal. Re-evaluation then exposes
repair dependencies induced elsewhere in the formula.

This is a deterministic formula-derived recurrence, not a universal SAT
algorithm. It can cycle or become trapped on other inputs. The proofs below
cover only the existing one-bit/pair/triple regression fixture. No satisfying
assignment is passed to the recurrence. No polynomial global bound is claimed.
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

/-- Exact count of currently violated clauses. -/
def violationCount {n : ℕ} (a : Assignment n) (f : CNF n) : Nat :=
  (f.filter fun c => !(evalClause a c)).length

/-- Score a proposed literal repair by the total number of false clauses
after its flip, including both the repaired clause and induced dependencies. -/
def repairScore {n : ℕ} (a : Assignment n) (f : CNF n)
    (l : Literal n) : Nat :=
  violationCount (flipVariable a l.varIndex) f

/-- Choose a minimum-score literal from a nonempty clause. The <= comparison
deliberately resolves equal scores toward the later literal. -/
def bestRepairLiteral {n : ℕ} (a : Assignment n) (f : CNF n)
    (c : Clause n) : Option (Literal n) :=
  match c with
  | [] => none
  | l :: ls =>
      some (ls.foldl
        (fun best candidate =>
          if repairScore a f best ≤ repairScore a f candidate
          then candidate else best) l)

/-- One deterministic repair event: find the first false clause, score all
literal flips by their whole-formula effect, then take the minimum-score flip.
Empty clauses and already-satisfied formulas produce a self-loop. -/
def repairStep {n : ℕ} (a : Assignment n) (f : CNF n) : Assignment n :=
  match f.find? (fun c => !(evalClause a c)) with
  | none => a
  | some c =>
      match bestRepairLiteral a f c with
      | none => a
      | some l => flipVariable a l.varIndex

/-- Fuel-bounded recurrence; each step re-evaluates the entire CNF. -/
def repairRun {n : ℕ} : Nat → Assignment n → CNF n → Assignment n
  | 0, a, _ => a
  | fuel + 1, a, f => repairRun fuel (repairStep a f) f

/-- The one-bit trap is escaped by the formula-derived dependency recurrence. -/
theorem one_bit_trap_repaired_by_dependency_chain :
    evalCNF (repairRun 3 stationaryAssignment witnessFormula)
      witnessFormula = true := by
  decide

/-- The pair-stationary positive-energy assignment is escaped as well. -/
theorem pair_trap_repaired_by_dependency_chain :
    evalCNF (repairRun 3
      TripleResonanceRegression.pairStationaryAssignment witnessFormula)
      witnessFormula = true := by
  decide

/-- The triple-regression starting point reaches the independently checked
satisfying state without supplying that state to the recurrence. -/
theorem triple_trap_repaired_by_dependency_chain :
    repairRun 3
      TripleResonanceRegression.pairStationaryAssignment witnessFormula =
        satisfyingAssignment := by
  decide

/-- The original one-bit and pair controllers are stationary at their
positive-energy states, while this recurrence reaches zero energy on both. -/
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
