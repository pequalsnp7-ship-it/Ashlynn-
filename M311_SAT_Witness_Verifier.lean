import Mathlib

/-!
# SAT witness verifier: soundness and completeness

This module formalizes the verification side of SAT. It does not claim to
find a satisfying assignment, encode arbitrary formulas into one 311-bit
word, prove SEB reachability, or establish a polynomial running time.
The assignment is supplied as a witness.
-/

namespace M311
namespace Complexity
namespace SAT

/-- A literal is a variable together with its polarity. -/
structure Literal (n : ℕ) where
  varIndex : Fin n
  isPositive : Bool
  deriving DecidableEq, Repr

abbrev Clause (n : ℕ) := List (Literal n)
abbrev CNF (n : ℕ) := List (Clause n)
abbrev Assignment (n : ℕ) := Fin n → Bool

/-- Boolean semantics of a signed literal. -/
def evalLiteral {n : ℕ} (a : Assignment n) (l : Literal n) : Bool :=
  if l.isPositive then a l.varIndex else !(a l.varIndex)

/-- A clause is true when at least one literal is true. -/
def evalClause {n : ℕ} (a : Assignment n) (c : Clause n) : Bool :=
  c.any (evalLiteral a)

/-- A CNF is true when every clause is true. -/
def evalCNF {n : ℕ} (a : Assignment n) (f : CNF n) : Bool :=
  f.all (evalClause a)

/-- Declarative clause semantics, independent of the list Boolean operators. -/
def ClauseSatisfied {n : ℕ} (a : Assignment n) (c : Clause n) : Prop :=
  ∃ l, l ∈ c ∧ evalLiteral a l = true

/-- Declarative CNF semantics. -/
def CNFSatisfied {n : ℕ} (a : Assignment n) (f : CNF n) : Prop :=
  ∀ c, c ∈ f → ClauseSatisfied a c

/-- The executable witness checker. Its input includes the proposed assignment. -/
def checkWitness {n : ℕ} (f : CNF n) (a : Assignment n) : Bool :=
  evalCNF a f

theorem evalClause_correct {n : ℕ} (a : Assignment n) (c : Clause n) :
    evalClause a c = true ↔ ClauseSatisfied a c := by
  simp [evalClause, ClauseSatisfied]

theorem evalCNF_correct {n : ℕ} (a : Assignment n) (f : CNF n) :
    evalCNF a f = true ↔ CNFSatisfied a f := by
  simp [evalCNF, CNFSatisfied, evalClause_correct]

/-- Soundness: an accepted witness satisfies every clause. -/
theorem witness_checker_sound {n : ℕ} (f : CNF n) (a : Assignment n)
    (h : checkWitness f a = true) : CNFSatisfied a f := by
  exact (evalCNF_correct a f).mp h

/-- Completeness for supplied witnesses: every satisfying assignment is accepted. -/
theorem witness_checker_complete {n : ℕ} (f : CNF n) (a : Assignment n)
    (h : CNFSatisfied a f) : checkWitness f a = true := by
  exact (evalCNF_correct a f).mpr h

/-- Exact iff specification of the independent checker. -/
theorem witness_checker_iff {n : ℕ} (f : CNF n) (a : Assignment n) :
    checkWitness f a = true ↔ CNFSatisfied a f :=
  evalCNF_correct a f

/-- SAT means that at least one assignment is accepted by the witness checker. -/
def IsSAT {n : ℕ} (f : CNF n) : Prop :=
  ∃ a : Assignment n, checkWitness f a = true

/-- A satisfying assignment is a certificate that the formula is SAT. -/
theorem sat_has_semantic_witness {n : ℕ} (f : CNF n)
    (h : IsSAT f) : ∃ a : Assignment n, CNFSatisfied a f := by
  rcases h with ⟨a, ha⟩
  exact ⟨a, witness_checker_sound f a ha⟩

/-- Conversely, a semantic satisfying assignment is accepted as a certificate. -/
theorem semantic_witness_proves_sat {n : ℕ} (f : CNF n)
    (h : ∃ a : Assignment n, CNFSatisfied a f) : IsSAT f := by
  rcases h with ⟨a, ha⟩
  exact ⟨a, witness_checker_complete f a ha⟩

end SAT
end Complexity
end M311
