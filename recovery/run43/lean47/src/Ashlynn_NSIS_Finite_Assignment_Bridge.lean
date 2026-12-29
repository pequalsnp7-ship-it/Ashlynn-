import Ashlynn_NSIS_DIMACS_Boundary

/-!
Ashlynn NSIS / M-311 — finite assignment representation bridge.

This module proves a representation fact only: the bounded `Fin n → Bool`
assignment used by the DIMACS parser has exactly the same literal, clause,
and formula semantics after conversion to the general-CNF verifier AST.

It does not define or prove an M-311 state encoder/decoder.  In particular,
no claim is made that an arbitrary rotor/Grassmannian state decodes to a
satisfying assignment.  That requires the concrete state representation and
its decoder to be specified first.
-/

namespace AshlynnNSIS.DIMACS

open AshlynnNSIS

/-- Evaluate a bounded literal directly on its finite assignment domain. -/
def finiteEvalLit {n : Nat} (a : FiniteAssignment n) (l : FiniteLit n) : Bool :=
  decide (a l.1 = l.2)

/-- Finite-clause semantics; an empty clause is false. -/
def FiniteClauseSat {n : Nat} (a : FiniteAssignment n) :
    FiniteClause n → Prop
  | [] => False
  | l :: ls => finiteEvalLit a l = true ∨ FiniteClauseSat a ls

/-- Finite-CNF semantics; an empty formula is true. -/
def FiniteFormulaSat {n : Nat} (a : FiniteAssignment n) :
    FiniteCNF n → Prop
  | [] => True
  | c :: cs => FiniteClauseSat a c ∧ FiniteFormulaSat a cs

/-- One bounded literal has the same value in both representations. -/
theorem finiteEvalLit_general_iff {n : Nat}
    (a : FiniteAssignment n) (l : FiniteLit n) :
    finiteEvalLit a l = evalLit (extendFiniteAssignment a) (toGeneralLiteral l) := by
  simp [finiteEvalLit, evalLit, toGeneralLiteral, extendFiniteAssignment_onFin]

/-- Clause satisfaction is preserved by the finite-to-general literal adapter. -/
theorem finiteClauseSat_general_iff {n : Nat}
    (a : FiniteAssignment n) (c : FiniteClause n) :
    FiniteClauseSat a c ↔ ClauseSat (extendFiniteAssignment a) (toGeneralClause c) := by
  induction c with
  | nil => simp [FiniteClauseSat, ClauseSat, toGeneralClause]
  | cons l ls ih =>
      simp [FiniteClauseSat, ClauseSat, toGeneralClause,
        finiteEvalLit_general_iff, ih]

/-- Formula satisfaction is preserved by the finite-to-general CNF adapter. -/
theorem finiteFormulaSat_general_iff {n : Nat}
    (a : FiniteAssignment n) (φ : FiniteCNF n) :
    FiniteFormulaSat a φ ↔ FormulaSat (extendFiniteAssignment a) (toGeneralCNF φ) := by
  induction φ with
  | nil => simp [FiniteFormulaSat, FormulaSat, toGeneralCNF]
  | cons c cs ih =>
      simp [FiniteFormulaSat, FormulaSat, toGeneralCNF,
        finiteClauseSat_general_iff, ih]

/--
The independent parsed-input verifier accepts exactly when the bounded finite
assignment satisfies the parser's finite CNF.  This is the assignment-side
representation theorem; parser correctness against arbitrary source bytes is
still a separate obligation.
-/
theorem verifyParsed_finite_iff {raw : String}
    (p : ParsedDimacs raw)
    (a : FiniteAssignment p.core.variableCount) :
    verifyParsed p a = true ↔ FiniteFormulaSat a p.core.clauses := by
  rw [verifyParsed_iff]
  exact (finiteFormulaSat_general_iff a p.core.clauses).symm

/-- Accepted parsed candidates satisfy the finite source-clause semantics. -/
theorem acceptedParsedFiniteWitness_sound {raw : String}
    (p : ParsedDimacs raw)
    (a : FiniteAssignment p.core.variableCount)
    (h : verifyParsed p a = true) :
    FiniteFormulaSat a p.core.clauses :=
  (verifyParsed_finite_iff p a).mp h

/-- The finite assignment adapter is injective on the declared variable range. -/
theorem extendFiniteAssignment_injective {n : Nat}
    {a b : FiniteAssignment n}
    (h : extendFiniteAssignment a = extendFiniteAssignment b) : a = b := by
  funext i
  have hi := congrFun h i.val
  simpa [extendFiniteAssignment] using hi

end AshlynnNSIS.DIMACS
