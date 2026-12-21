import M311_Coupled_Population_Dynamics
import M311_Four_Variable_Global_Regression
import M311_Global_Reachability_Obstruction

/-!
# Clause-population state: exact representation and regression boundary

This module formalizes the whole-formula clause rows carried by a Boolean
population, their preservation under the implemented exact M-311 transition,
the four-coordinate regression boundary, and the link from zero row energy
to the independent SAT witness checker.

It does not assert universal escape. The imported reachability obstruction
is a counterexample to universal escape for the current one-coordinate
controller. No satisfying assignment is used as an input to the invariant
or transition definitions below.
-/

namespace M311
namespace ClausePopulationGlobalInvariant

open M311.Complexity.SAT
open M311.CoupledPopulation

variable {n K : ℕ}

/-- One row records the truth value of every clause for one population member. -/
/-- The row is the complete ordered list of clauses violated by one
population member; no clauses are sampled or dropped. -/
def clauseViolationRow (f : CNF n) (X : Population n K) (r : Fin K) :
    List (Clause n) :=
  f.filter fun c => !(evalClause (X r) c)

/-- Exact number of entries in a member's whole-formula violation row. -/
def rowViolationCount (f : CNF n) (X : Population n K) (r : Fin K) : ℕ :=
  (clauseViolationRow f X r).length

/-- The state stores the formula and all Boolean population members.
Clause rows are recomputed from these two authoritative fields. -/
structure ClausePopulationState (n K : ℕ) where
  formula : CNF n
  population : Population n K

/-- The clause-population consistency invariant: every member row has
exactly the same violation count as the independent whole-formula
clause evaluation used by the M-311 energy. -/
def ClausePopulationInvariant (S : ClausePopulationState n K) : Prop :=
  ∀ r, rowViolationCount S.formula S.population r =
    memberViolationEnergy (S.population r) S.formula

/-- Both sides count false evaluations of all clauses, not a sampled
or per-clause-local surrogate. -/
theorem clause_population_invariant_holds (S : ClausePopulationState n K) :
    ClausePopulationInvariant S := by
  intro r
  intro r
  rfl

/-- The actual implemented exact-spectrum M-311 transition, lifted to the
state carrying the unchanged input formula. -/
def actualM311Transition (S : ClausePopulationState n K) :
    ClausePopulationState n K :=
  ⟨S.formula, exactCoupledStep S.population S.formula⟩

/-- The actual transition does not mutate, weaken, or sample the formula. -/
theorem actual_transition_preserves_formula (S : ClausePopulationState n K) :
    (actualM311Transition S).formula = S.formula := rfl

/-- The whole-formula clause-row invariant is preserved by the actual
transition because rows are recomputed exactly from its resulting Boolean
population and the unchanged CNF. -/
theorem actual_transition_preserves_clause_population_invariant
    (S : ClausePopulationState n K) :
    ClausePopulationInvariant (actualM311Transition S) := by
  exact clause_population_invariant_holds (actualM311Transition S)

/-- The invariant accounts for the complete clause population energy,
summing every clause violation for every population member. -/
theorem global_energy_is_sum_of_clause_rows
    (S : ClausePopulationState n K) :
    booleanEnergy S.population S.formula =
      ∑ r : Fin K, rowViolationCount S.formula S.population r := by
  simp [booleanEnergy, rowViolationCount, clauseViolationRow,
    memberViolationEnergy]

/-- The four-coordinate regression is included without weakening its
support requirement: every proper mask is non-decreasing, while the full
four-coordinate transition reaches the satisfying target and strictly
lowers the implemented Lagrangian. -/
theorem four_coordinate_regression_accommodated :
    (∀ mask : Fin 16, mask.val ≠ 15 →
      informationLagrangian
        (M311.FourVariableGlobalRegression.maskedPopulation mask)
        M311.FourVariableGlobalRegression.formula ≥
      informationLagrangian
        M311.FourVariableGlobalRegression.initialPopulation
        M311.FourVariableGlobalRegression.formula) ∧
    M311.FourVariableGlobalRegression.flipMask 15 =
      M311.FourVariableGlobalRegression.satisfying ∧
    informationLagrangian
      (M311.FourVariableGlobalRegression.maskedPopulation 15)
      M311.FourVariableGlobalRegression.formula <
    informationLagrangian
      M311.FourVariableGlobalRegression.initialPopulation
      M311.FourVariableGlobalRegression.formula := by
  exact ⟨M311.FourVariableGlobalRegression.every_proper_mask_non_decreasing,
    M311.FourVariableGlobalRegression.full_mask_reaches_witness.1,
    M311.FourVariableGlobalRegression.full_mask_reaches_witness.2⟩

/-- A member has zero whole-formula violation count exactly when the
independent SAT witness checker accepts that member's assignment. -/
theorem member_zero_energy_iff_checker
    (f : CNF n) (a : Assignment n) :
    memberViolationEnergy a f = 0 ↔ checkWitness f a = true := by
  simp [memberViolationEnergy, checkWitness, evalCNF]

/-- If total population energy is zero, every member is accepted by the
independent SAT witness checker. This derives accepted witnesses from the
zero-energy population; it does not assume a satisfying assignment. -/
theorem zero_population_energy_gives_verified_members
    (f : CNF n) (X : Population n K)
    (hzero : booleanEnergy X f = 0) :
    ∀ r : Fin K, checkWitness f (X r) = true := by
  intro r
  have hle : memberViolationEnergy (X r) f ≤ booleanEnergy X f := by
    unfold booleanEnergy
    exact Finset.single_le_sum (fun _ _ => Nat.zero_le _)
      (Finset.mem_univ r)
  have hmember : memberViolationEnergy (X r) f = 0 := by
    omega
  exact (member_zero_energy_iff_checker f (X r)).mp hmember

/-- Accepted members are semantically satisfying, by the verifier's
kernel-checked soundness theorem. -/
theorem zero_population_energy_is_semantically_verified
    (f : CNF n) (X : Population n K)
    (hzero : booleanEnergy X f = 0) :
    ∀ r : Fin K, CNFSatisfied (X r) f := by
  intro r
  exact witness_checker_sound f (X r)
    (zero_population_energy_gives_verified_members f X hzero r)

/-!
## Explicit non-claim: universal escape

The imported positive-energy SAT trap proves that the current exact
one-coordinate controller can hold at positive energy on a satisfiable
formula. Therefore no theorem deriving universal escape from this transition
and the invariant above is available. The missing result is a new,
explicitly defined coordinated transition plus a proof that it escapes every
positive-energy satisfiable state without receiving a satisfying witness.
-/

end ClausePopulationGlobalInvariant
end M311
