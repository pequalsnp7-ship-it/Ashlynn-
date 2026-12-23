import M311_Bounded_Pair_Resonance

/-!
# Pair-resonance reachability obstruction

This regression constructs a satisfiable 3-CNF and a positive-energy
population state at which no coordinated two-coordinate move strictly
decreases the implemented Information-Lagrangian. A simultaneous
three-coordinate move reaches a satisfying assignment.

This refutes universal reachability for the present bounded pair controller.
It does not refute all possible M-311 transition mechanisms or P = NP.
-/ 

namespace M311
namespace Complexity
namespace SAT
namespace PairReachabilityAudit

open M311.CoupledPopulation
open M311.Complexity.SAT

private def x : Fin 3 := ⟨0, by decide⟩
private def y : Fin 3 := ⟨1, by decide⟩
private def z : Fin 3 := ⟨2, by decide⟩

private def pos (i : Fin 3) : Literal 3 := ⟨i, true⟩
private def neg (i : Fin 3) : Literal 3 := ⟨i, false⟩

/-- A six-clause 3-CNF with a satisfying assignment. -/
def pairTrapFormula : CNF 3 :=
  [ [pos x, pos x, neg z]
  , [pos x, neg x, neg y]
  , [neg x, neg x, neg z]
  , [pos y, pos y, neg x]
  , [pos x, pos x, pos z]
  , [neg x, neg z, neg z] ]

/-- A positive-energy state: x=false, y=false, z=true. -/
def pairTrapAssignment : Assignment 3 :=
  fun i => if i = x then false else if i = y then false else true

/-- The satisfying state: x=true, y=true, z=false. -/
def pairTrapSatisfyingAssignment : Assignment 3 :=
  fun i => if i = x then true else if i = y then true else false

def pairTrapPopulation : Population 3 1 :=
  fun _ => pairTrapAssignment

/-- The formula is satisfiable, independently of the controller. -/
theorem pairTrapFormula_is_sat : IsSAT pairTrapFormula := by
  refine ⟨pairTrapSatisfyingAssignment, ?_⟩
  decide

/-- The initial population has exactly one violated clause. -/
theorem pairTrap_positive_energy :
    booleanEnergy pairTrapPopulation pairTrapFormula = 1 := by
  decide

/-- No one-coordinate or two-coordinate flip strictly improves the
Boolean violation count at this state. -/
theorem no_single_or_pair_flip_improves :
    ∀ i : Fin 3, memberViolationEnergy
        (fun k => if k = i then !(pairTrapAssignment k)
          else pairTrapAssignment k) pairTrapFormula ≥ 1 ∧
      ∀ j : Fin 3, i.val < j.val →
        memberViolationEnergy
          (fun k => if k = i ∨ k = j then !(pairTrapAssignment k)
            else pairTrapAssignment k) pairTrapFormula ≥ 1 := by
  intro i
  constructor
  · fin_cases i <;> decide
  · intro j hij
    fin_cases i <;> fin_cases j <;> norm_num at hij ⊢ <;> decide

/-- No candidate in the actual bounded pair family lowers the exact
Information-Lagrangian. For one member, the secondary population terms
are constant, so this also records the pair-local energy trap. -/
theorem pair_controller_has_no_admissible_move :
    admissiblePairMoves pairTrapPopulation pairTrapFormula = [] := by
  classical
  decide

/-- The bounded pair controller therefore remains at positive energy. -/
theorem pair_controller_is_trapped :
    pairCoupledStep pairTrapPopulation pairTrapFormula =
        pairTrapPopulation ∧
      booleanEnergy (pairCoupledStep pairTrapPopulation pairTrapFormula)
        pairTrapFormula = 1 := by
  constructor
  · simp [pairCoupledStep, pair_controller_has_no_admissible_move]
  · rw [pair_controller_is_trapped_state]
    exact pairTrap_positive_energy
where
  pair_controller_is_trapped_state :
      pairCoupledStep pairTrapPopulation pairTrapFormula =
        pairTrapPopulation := by
    simp [pairCoupledStep, pair_controller_has_no_admissible_move]

/-- Flip all three coordinates simultaneously. -/
def tripleResonanceMove (X : Population 3 1) : Population 3 1 :=
  fun r i => !(X r i)

/-- The three-coordinate move reaches the independently checked witness. -/
theorem triple_move_reaches_sat :
    booleanEnergy (tripleResonanceMove pairTrapPopulation)
      pairTrapFormula = 0 := by
  decide

/-- The three-coordinate move strictly lowers the actual implemented
Information-Lagrangian on this pair-stationary SAT instance. -/
theorem triple_move_strictly_lowers_lagrangian :
    informationLagrangian (tripleResonanceMove pairTrapPopulation)
        pairTrapFormula <
      informationLagrangian pairTrapPopulation pairTrapFormula := by
  decide

/-- The pair controller is not universally SAT-reaching: this SAT input
and positive-energy initial state are a kernel-checkable counterexample. -/
theorem pair_controller_not_globally_reachable :
    IsSAT pairTrapFormula ∧
    booleanEnergy pairTrapPopulation pairTrapFormula = 1 ∧
    pairCoupledStep pairTrapPopulation pairTrapFormula =
      pairTrapPopulation ∧
    ∀ t : Nat,
      booleanEnergy
        (pairCoupledOrbit pairTrapPopulation pairTrapFormula t)
        pairTrapFormula ≠ 0 := by
  refine ⟨pairTrapFormula_is_sat, pairTrap_positive_energy,
    pair_controller_is_trapped.1, ?_⟩
  intro t
  induction t with
  | zero =>
      rw [pairTrap_positive_energy]
      decide
  | succ t ih =>
      simp [pairCoupledOrbit, pair_controller_is_trapped.1, ih]

end PairReachabilityAudit
end SAT
end Complexity
end M311
