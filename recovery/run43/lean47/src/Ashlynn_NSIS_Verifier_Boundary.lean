import Std

/-!
Ashlynn NSIS / M-311: finite Boolean verifier boundary.

This module deliberately specifies verification over an already-parsed CNF AST.
It does NOT claim DIMACS parser correctness, SAT completeness, UNSAT certification,
or any property of the M-311 population transition.
The verifier is independent of candidate ranking and population dynamics.
-/

namespace AshlynnNSIS

abbrev Var := Nat
abbrev Lit := Var × Bool
abbrev Clause := List Lit
abbrev CNF := List Clause
abbrev Assignment := Var → Bool

/-- Evaluate a signed literal: the second component is its required polarity. -/
def evalLit (a : Assignment) (l : Lit) : Bool :=
  decide (a l.1 = l.2)

/-- Finite, recursive clause semantics. The empty clause is false. -/
def ClauseSat (a : Assignment) : Clause → Prop
  | [] => False
  | l :: ls => evalLit a l = true ∨ ClauseSat a ls

/-- Finite, recursive CNF semantics. The empty conjunction is true. -/
def FormulaSat (a : Assignment) : CNF → Prop
  | [] => True
  | c :: cs => ClauseSat a c ∧ FormulaSat a cs

/-- Independent Boolean verifier for a parsed CNF and a candidate assignment. -/
def verifyAssignment (φ : CNF) (a : Assignment) : Bool :=
  decide (FormulaSat a φ)

/-- The verifier accepts exactly when the assignment satisfies the parsed CNF. -/
theorem verifyAssignment_iff (φ : CNF) (a : Assignment) :
    verifyAssignment φ a = true ↔ FormulaSat a φ := by
  simp [verifyAssignment]

/-- Every accepted candidate is a satisfying assignment for this exact CNF AST. -/
theorem accepted_witness_sound (φ : CNF) (a : Assignment)
    (h : verifyAssignment φ a = true) : FormulaSat a φ :=
  (verifyAssignment_iff φ a).mp h

/-- An empty clause makes the entire CNF unsatisfied. -/
theorem empty_clause_rejects (cs : CNF) (a : Assignment) :
    verifyAssignment ([] :: cs) a = false := by
  simp [verifyAssignment, FormulaSat, ClauseSat]

/-- An empty CNF is satisfied by every assignment. -/
theorem empty_cnf_accepts (a : Assignment) :
    verifyAssignment [] a = true := by
  simp [verifyAssignment, FormulaSat]

end AshlynnNSIS
