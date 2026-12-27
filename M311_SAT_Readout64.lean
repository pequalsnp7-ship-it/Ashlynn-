import M311_SAT_Witness_Verifier

/-!
# Step-64 candidate readout boundary

This ports the archived step-64 verifier bridge to the canonical SAT witness
checker. The state trajectory and decoder remain explicit inputs. A failed or
missing candidate returns `notEstablished`; it never asserts UNSAT.
-/

namespace M311
namespace Complexity
namespace SAT

/-- The project readout index: the answer is sampled after the step-63 transition. -/
def readoutStep : ℕ := 64

inductive ReadoutResult (n : ℕ) where
  | verifiedSat : Assignment n → ReadoutResult n
  | notEstablished : ReadoutResult n

/-- Only an independently accepted original-CNF witness becomes verified SAT. -/
def verifyCandidate {n : ℕ} (f : CNF n)
    (candidate : Option (Assignment n)) : ReadoutResult n :=
  match candidate with
  | none => .notEstablished
  | some a => if checkWitness f a then .verifiedSat a else .notEstablished

/-- Any candidate emitted as verified SAT passed the independent CNF checker. -/
theorem verifyCandidate_sound {n : ℕ} (f : CNF n)
    (candidate : Option (Assignment n)) (a : Assignment n)
    (h : verifyCandidate f candidate = .verifiedSat a) :
    checkWitness f a = true := by
  cases candidate with
  | none => simp [verifyCandidate] at h
  | some c =>
      cases hc : checkWitness f c with
      | false => simp [verifyCandidate, hc] at h
      | true =>
          have hEq : c = a := by
            simpa [verifyCandidate, hc] using h
          subst a
          exact hc

/-- Fixed step-64 readout through a supplied state decoder. -/
def readoutAt64 {State : Type} {n : ℕ}
    (rho : ℕ → State) (decodeState : State → Option (Assignment n))
    (f : CNF n) : ReadoutResult n :=
  verifyCandidate f (decodeState (rho readoutStep))

/-- Step-64 acceptance implies the original CNF is satisfied. -/
theorem step64_verified_answer_sound {State : Type} {n : ℕ}
    (rho : ℕ → State) (decodeState : State → Option (Assignment n))
    (f : CNF n) (a : Assignment n)
    (h : readoutAt64 rho decodeState f = .verifiedSat a) :
    CNFSatisfied a f := by
  exact witness_checker_sound f a
    (verifyCandidate_sound f (decodeState (rho readoutStep)) a h)

/-- Equal step-64 states produce equal readouts for a fixed decoder and formula. -/
theorem step64_readout_deterministic {State : Type} {n : ℕ}
    (rho sigma : ℕ → State) (decodeState : State → Option (Assignment n))
    (f : CNF n) (h : rho readoutStep = sigma readoutStep) :
    readoutAt64 rho decodeState f = readoutAt64 sigma decodeState f := by
  simp [readoutAt64, h]

#print axioms verifyCandidate_sound
#print axioms step64_verified_answer_sound
#print axioms step64_readout_deterministic

end SAT
end Complexity
end M311
