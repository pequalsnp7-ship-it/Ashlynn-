import M311_SAT_Witness_Verifier

/-!
# Finite M-311 witness regression

This theorem pins the archived three-variable fixture to the canonical
M311 SAT witness checker.  It is a concrete SAT witness proof, not a
general witness-generation or polynomial-time decision theorem.
-/

namespace M311
namespace Complexity
namespace SAT

/-- The three-clause fixture from the independent population-base report:
    (x₁ ∨ x₂) ∧ (¬x₁ ∨ x₃) ∧ (x₂ ∨ ¬x₃). -/
def finiteWitnessFixture : CNF 3 :=
  [ [⟨0, true⟩, ⟨1, true⟩]
  , [⟨0, false⟩, ⟨2, true⟩]
  , [⟨1, true⟩, ⟨2, false⟩]
  ]

/-- P010: x₁ = false, x₂ = true, x₃ = false. -/
def finiteWitnessP010 : Assignment 3 :=
  fun i => decide (i.val = 1)

/-- The independent executable checker accepts P010 on the original CNF. -/
theorem finiteWitnessP010_accepted :
    checkWitness finiteWitnessFixture finiteWitnessP010 = true := by
  decide

/-- Kernel-level semantic witness: every original clause is satisfied. -/
theorem finiteWitnessP010_satisfies :
    CNFSatisfied finiteWitnessP010 finiteWitnessFixture :=
  witness_checker_sound finiteWitnessFixture finiteWitnessP010
    finiteWitnessP010_accepted

/-- The fixture is satisfiable, with P010 as its explicit witness. -/
theorem finiteWitnessFixture_isSAT : IsSAT finiteWitnessFixture :=
  ⟨finiteWitnessP010, finiteWitnessP010_accepted⟩


/-- The local tiny_sat.cnf regression: (x₁ ∨ x₂ ∨ x₃) ∧
    (¬x₁ ∨ x₂ ∨ x₃) ∧ (x₁ ∨ ¬x₂ ∨ x₃). -/
def tinySatFixture : CNF 3 :=
  [ [⟨0, true⟩, ⟨1, true⟩, ⟨2, true⟩]
  , [⟨0, false⟩, ⟨1, true⟩, ⟨2, true⟩]
  , [⟨0, true⟩, ⟨1, false⟩, ⟨2, true⟩]
  ]

/-- P110: x₁ = true, x₂ = true, x₃ = false. -/
def tinySatWitnessP110 : Assignment 3 :=
  fun i => decide (i.val < 2)

/-- The local population runner's P110 candidate passes the canonical checker. -/
theorem tinySatWitnessP110_accepted :
    checkWitness tinySatFixture tinySatWitnessP110 = true := by
  decide

theorem tinySatWitnessP110_satisfies :
    CNFSatisfied tinySatWitnessP110 tinySatFixture :=
  witness_checker_sound tinySatFixture tinySatWitnessP110
    tinySatWitnessP110_accepted

theorem tinySatFixture_isSAT : IsSAT tinySatFixture :=
  ⟨tinySatWitnessP110, tinySatWitnessP110_accepted⟩

#print axioms tinySatWitnessP110_accepted
#print axioms tinySatWitnessP110_satisfies
#print axioms tinySatFixture_isSAT

#print axioms finiteWitnessP010_accepted
#print axioms finiteWitnessP010_satisfies
#print axioms finiteWitnessFixture_isSAT

end SAT
end Complexity
end M311
