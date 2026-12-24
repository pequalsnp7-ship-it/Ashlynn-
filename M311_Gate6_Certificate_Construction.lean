import M311_SAT_Exhaustive_Decision

/-!
# Gate 6: total SAT / UNSAT certificate construction baseline

This module constructs one of two independently checkable outcomes for every
finite CNF: a checked satisfying assignment, or a proof that every assignment
is rejected by the independent witness checker.

IMPORTANT SCOPE:
* This closes the finite semantic certificate-construction boundary.
* The construction is exhaustive over Assignment n and therefore has a
  2^n-sized search space in the worst case.
* It is NOT a polynomial-time construction.
* It does NOT supply the missing universal, witness-independent M-311
  manifold driver/selector.
* It does NOT turn a fixed-point theorem into SAT reachability.

The selector and polynomial bit-cost theorem remain separate obligations.
-/ 

namespace M311
namespace Complexity
namespace SAT

/-- A complete decision certificate: either a checked SAT assignment or
a universal rejection proof for the independent Boolean verifier. -/
inductive Gate6DecisionCertificate {n : ℕ} (f : CNF n) where
  | sat (assignment : Assignment n)
      (accepted : checkWitness f assignment = true)
  | unsat
      (allRejected : ∀ assignment : Assignment n,
        checkWitness f assignment = false)

/-- The certificate's mathematical correctness predicate. -/
def Gate6DecisionCertificate.Correct {n : ℕ} {f : CNF n} :
    Gate6DecisionCertificate f → Prop
  | .sat a accepted => IsSAT f
  | .unsat allRejected => ¬ IsSAT f

/-- Every certificate accepted by this datatype is semantically correct. -/
theorem gate6_certificate_correct {n : ℕ} {f : CNF n}
    (c : Gate6DecisionCertificate f) :
    c.Correct := by
  cases c with
  | sat a accepted =>
      exact ⟨a, accepted⟩
  | unsat allRejected =>
      intro hsat
      rcases hsat with ⟨a, accepted⟩
      have hrejected := allRejected a
      simp [accepted] at hrejected

/-- Finite exhaustive construction of a complete certificate for every CNF.
This is a classical specification-level construction, not a polynomial
algorithm and not the M-311 universal driver. -/
noncomputable def constructGate6Certificate {n : ℕ} (f : CNF n) :
    Gate6DecisionCertificate f := by
  classical
  by_cases hsat : IsSAT f
  · rcases hsat with ⟨a, accepted⟩
    exact .sat a accepted
  · apply .unsat
    intro a
    have hnot : checkWitness f a ≠ true := by
      intro accepted
      exact hsat ⟨a, accepted⟩
    cases hv : checkWitness f a with
    | false => rfl
    | true => exact False.elim (hnot hv)

/-- The constructed certificate always has the correct SAT or UNSAT
meaning. This is total semantic completeness, with no promise on cost. -/
theorem constructGate6Certificate_correct {n : ℕ} (f : CNF n) :
    (constructGate6Certificate f).Correct :=
  gate6_certificate_correct (constructGate6Certificate f)

/-- The UNSAT branch is a universal verifier statement, not merely failure
to find a witness in a bounded M-311 population. -/
theorem unsat_certificate_excludes_every_assignment {n : ℕ} {f : CNF n}
    (h : ∀ a : Assignment n, checkWitness f a = false) :
    ¬ IsSAT f := by
  intro hsat
  rcases hsat with ⟨a, ha⟩
  have hfalse := h a
  simp [ha] at hfalse

/-- The SAT branch is independently checkable by the existing witness
checker and its audited soundness theorem. -/
theorem sat_certificate_independently_checks {n : ℕ} {f : CNF n}
    (a : Assignment n) (h : checkWitness f a = true) :
    CNFSatisfied a f :=
  witness_checker_sound f a h

/-- The exhaustive reference space contains exactly 2^n assignments.
This is the explicit reason this baseline cannot be presented as the
requested polynomial-time M-311 decision theorem. -/
theorem gate6_exhaustive_space_cardinality (n : ℕ) :
    Fintype.card (Assignment n) = 2 ^ n :=
  assignment_space_cardinality n

end SAT
end Complexity
end M311
