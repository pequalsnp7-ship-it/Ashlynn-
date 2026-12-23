import M311_SAT_Witness_Verifier
import Std.Tactic.BVDecide.LRAT.Checker

/-!
# LRAT soundness bridge for M-311 CNFs

The LRAT producer is deliberately absent from the trusted interface: the only
input from a producer is an Array IntAction. The Lean checker and its
soundness theorem establish UNSAT of the translated standard CNF.

This file proves the translation preserves the existing M-311 Boolean CNF
semantics. It makes no certificate-size, proof-generation-time, or
worst-case polynomial-time claim.
-/

namespace M311
namespace Complexity
namespace SAT

/-- Embed an n-variable M-311 assignment into the Nat-indexed LRAT CNF
    universe. Variables outside Fin n are assigned false; they do not occur
    in the encoded formula. -/
def encodeLRATAssignment {n : ℕ} (a : Assignment n) : Nat → Bool :=
  fun i => if h : i < n then a ⟨i, h⟩ else false

/-- Preserve variable index and literal polarity in Lean's standard SAT
    representation. -/
def encodeLRATLiteral {n : ℕ} (l : Literal n) : Std.Sat.Literal Nat :=
  (l.varIndex.val, l.polarity)

/-- Translate one M-311 clause to the standard SAT clause representation. -/
def encodeLRATClause {n : ℕ} (c : Clause n) : Std.Sat.CNF.Clause Nat :=
  c.map encodeLRATLiteral

/-- Translate an M-311 CNF to the standard SAT CNF representation. -/
def encodeLRATCNF {n : ℕ} (f : CNF n) : Std.Sat.CNF Nat :=
  f.map encodeLRATClause

/-- Literal evaluation is preserved by the translation. -/
theorem encodeLRATLiteral_eval {n : ℕ} (a : Assignment n)
    (l : Literal n) :
    ((encodeLRATAssignment a) (encodeLRATLiteral l).1 ==
      (encodeLRATLiteral l).2) = evalLiteral a l := by
  simp only [encodeLRATLiteral]
  change (encodeLRATAssignment a l.varIndex == l.polarity) = evalLiteral a l
  have hvar : encodeLRATAssignment a l.varIndex = a l.varIndex := by
    simp [encodeLRATAssignment, l.varIndex.isLt]
  rw [hvar]
  cases hp : l.polarity <;> cases ha : a l.varIndex <;>
    simp [evalLiteral, hp, ha]

/-- Clause evaluation is preserved by the translation. -/
theorem encodeLRATClause_eval {n : ℕ} (a : Assignment n)
    (c : Clause n) :
    Std.Sat.CNF.Clause.eval (encodeLRATAssignment a)
      (encodeLRATClause c) = evalClause a c := by
  simp [encodeLRATClause, Std.Sat.CNF.Clause.eval, evalClause,
    Function.comp_def, encodeLRATLiteral_eval]

/-- Whole-formula evaluation is preserved by the translation. -/
theorem encodeLRATCNF_eval {n : ℕ} (a : Assignment n)
    (f : CNF n) :
    Std.Sat.CNF.eval (encodeLRATAssignment a) (encodeLRATCNF f) =
      evalCNF a f := by
  induction f with
  | nil =>
      rfl
  | cons c f ih =>
      change
        (Std.Sat.CNF.Clause.eval (encodeLRATAssignment a)
          (encodeLRATClause c) &&
          Std.Sat.CNF.eval (encodeLRATAssignment a)
            (encodeLRATCNF f)) =
        (evalClause a c && evalCNF a f)
      rw [encodeLRATClause_eval, ih]

/-- An accepted standard LRAT certificate proves that the original M-311
    Boolean CNF is UNSAT. The producer is an untrusted input. -/
theorem lrat_check_sound_for_m311 {n : ℕ} (f : CNF n)
    (lratProof : Array Std.Tactic.BVDecide.LRAT.IntAction)
    (hcheck :
      Std.Tactic.BVDecide.LRAT.check lratProof (encodeLRATCNF f) = true) :
    ¬ IsSAT f := by
  intro hsat
  rcases hsat with ⟨a, ha⟩
  have hstdUnsat :
      Std.Sat.CNF.Unsat (encodeLRATCNF f) :=
    Std.Tactic.BVDecide.LRAT.check_sound lratProof
      (encodeLRATCNF f) hcheck
  have hfalse := hstdUnsat (encodeLRATAssignment a)
  rw [encodeLRATCNF_eval] at hfalse
  change checkWitness f a = false at hfalse
  rw [ha] at hfalse
  cases hfalse

#print axioms encodeLRATCNF_eval
#print axioms lrat_check_sound_for_m311

end SAT
end Complexity
end M311
