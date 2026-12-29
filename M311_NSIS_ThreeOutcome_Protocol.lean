import M311_SAT_Witness_Verifier

/-!
# Ashlynn NSIS: three-outcome proof protocol

A stationary population is NOT an UNSAT result. The protocol separates
independently checked SAT evidence, proved UNSAT evidence, and unresolved
resonance. Unresolved resonance is never coerced into a decision.

This is a proof interface, not yet an executable UNSAT-certificate checker
or a polynomial-time SAT algorithm.
-/

namespace M311
namespace Complexity
namespace SAT
namespace NSISProtocol

variable {n : ℕ}

inductive DecisionEvidence (f : CNF n) : Type
  | sat (assignment : Assignment n)
      (accepted : checkWitness f assignment = true)
  | unsat (proof : ¬ IsSAT f)

inductive Outcome (f : CNF n) : Type
  | verifiedSAT (assignment : Assignment n)
  | verifiedUNSAT
  | unresolvedResonance

def report (f : CNF n) : Option (DecisionEvidence f) → Outcome f
  | none => .unresolvedResonance
  | some (.sat a _) => .verifiedSAT a
  | some (.unsat _) => .verifiedUNSAT

theorem report_sat_sound (f : CNF n) (a : Assignment n)
    (h : checkWitness f a = true) :
    report f (some (.sat a h)) = .verifiedSAT a := rfl

theorem report_unsat_sound (f : CNF n) (h : ¬ IsSAT f) :
    report f (some (.unsat h)) = .verifiedUNSAT := rfl

theorem no_evidence_is_unresolved (f : CNF n) :
    report f none = .unresolvedResonance := rfl

theorem unresolved_ne_unsat (f : CNF n) :
    Outcome.unresolvedResonance (f := f) ≠ Outcome.verifiedUNSAT (f := f) := by
  intro h
  cases h

end NSISProtocol
end SAT
end Complexity
end M311