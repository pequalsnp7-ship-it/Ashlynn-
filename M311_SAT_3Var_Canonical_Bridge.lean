import M311_SAT_Rotor_Bridge_Channel37
import M311_SAT_Witness_Verifier

/-!
# Ashlynn NSIS: canonical 3-variable Boolean semantics bridge

This module identifies the Channel-37 bridge's three-bit literals, clauses,
and formulas with the repository's independent general CNF verifier.
It closes the representation-semantics gap; it does not assume that the
parameterized rotor finds an accepted assignment.
-/

namespace Ashlynn3SATCanonicalBridge

open Ashlynn3SATRotorBridgeChannel37
open M311.Complexity.SAT

/-- Embed the three-bit readout into the canonical assignment type. -/
def toAssignment (a : Assignment3) : M311.Complexity.SAT.Assignment 3 :=
  fun i => lookup3 a i

/-- Embed a Channel-37 literal without changing its variable or polarity. -/
def toLiteral (l : Lit3) : M311.Complexity.SAT.Literal 3 :=
  ⟨l.idx, l.pol⟩

/-- Preserve all three literal positions in their original clause order. -/
def toClause (c : Clause3) : M311.Complexity.SAT.Clause 3 :=
  [toLiteral (c.lits 0), toLiteral (c.lits 1), toLiteral (c.lits 2)]

/-- Preserve the original conjunction and clause order. -/
def toFormula (φ : Formula3) : M311.Complexity.SAT.CNF 3 :=
  φ.clauses.map toClause

theorem evalLiteral_agrees (a : Assignment3) (l : Lit3) :
    M311.Complexity.SAT.evalLiteral (toAssignment a) (toLiteral l) =
      evalLit a l := by
  cases l with
  | mk idx pol =>
    cases pol <;>
      simp [M311.Complexity.SAT.evalLiteral, toAssignment, toLiteral,
        evalLit, lookup3]

theorem evalClause_agrees (a : Assignment3) (c : Clause3) :
    M311.Complexity.SAT.evalClause (toAssignment a) (toClause c) =
      Ashlynn3SATRotorBridgeChannel37.evalClause a c := by
  simp [M311.Complexity.SAT.evalClause, toClause,
    Ashlynn3SATRotorBridgeChannel37.evalClause, evalLiteral_agrees]
  exact (Bool.or_assoc _ _ _).symm

theorem evalFormula_agrees (a : Assignment3) (φ : Formula3) :
    M311.Complexity.SAT.evalCNF (toAssignment a) (toFormula φ) =
      Ashlynn3SATRotorBridgeChannel37.verify φ a := by
  simp only [M311.Complexity.SAT.evalCNF, toFormula,
    Ashlynn3SATRotorBridgeChannel37.verify, List.all_map]
  congr 1
  funext c
  exact evalClause_agrees a c

/-- Acceptance by the Channel-37 verifier is exactly acceptance by the
    independent repository-wide CNF witness checker. -/
theorem verifier_agrees_with_canonical_checker
    (φ : Formula3) (a : Assignment3) :
    Ashlynn3SATRotorBridgeChannel37.verify φ a =
      M311.Complexity.SAT.checkWitness (toFormula φ) (toAssignment a) := by
  symm
  exact evalFormula_agrees a φ

/-- A verified Channel-37 readout is a canonical SAT witness for its
    translated three-variable CNF. -/
theorem channel37_readout_is_canonical_sat_witness
    (φ : Formula3)
    (r : ParameterizedNewtonRotor Pop)
    (schedule : Fin 64 → Channel37Input)
    (init : Pop)
    (hAccepted : verify φ (readout64 r schedule init) = true) :
    M311.Complexity.SAT.IsSAT (toFormula φ) := by
  refine ⟨toAssignment (readout64 r schedule init), ?_⟩
  rw [← verifier_agrees_with_canonical_checker]
  exact hAccepted

#print axioms evalLiteral_agrees
#print axioms evalClause_agrees
#print axioms evalFormula_agrees
#print axioms verifier_agrees_with_canonical_checker
#print axioms channel37_readout_is_canonical_sat_witness

end Ashlynn3SATCanonicalBridge
