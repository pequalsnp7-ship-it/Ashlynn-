import M311_SAT_Witness_Verifier

/-!
# Independently checked UNSAT certificates

The certificate checker is separate from the M-311 candidate-generation
process. It checks complete assignment coverage and rejects every assignment
with the existing Boolean witness verifier.

This is an exact exhaustive reference certificate. Its certificate space has
2^n assignments; this module makes no polynomial-size or polynomial-time claim.
-/

namespace M311
namespace Complexity
namespace SAT

/-- An UNSAT certificate explicitly lists a finite set of assignments. -/
structure UnsatCertificate (n : ℕ) where
  assignments : Finset (Assignment n)

/--
The independent checker accepts only if the certificate covers every Boolean
assignment and every listed assignment is rejected by the witness checker.
-/
def checkUnsatCertificate {n : ℕ} (f : CNF n)
    (cert : UnsatCertificate n) : Bool :=
  decide (Finset.univ ⊆ cert.assignments ∧
    ∀ a ∈ cert.assignments, checkWitness f a = false)

/--
**Independent UNSAT soundness.** Acceptance by the certificate checker
implies that no Boolean assignment satisfies the CNF.
-/
theorem unsat_certificate_checker_sound {n : ℕ} (f : CNF n)
    (cert : UnsatCertificate n)
    (hcheck : checkUnsatCertificate f cert = true) :
    ¬ IsSAT f := by
  have hc := of_decide_eq_true hcheck
  rintro ⟨a, ha⟩
  have hmem : a ∈ cert.assignments :=
    hc.1 (Finset.mem_univ a)
  have hreject := hc.2 a hmem
  simp [ha] at hreject

/--
**Certificate completeness.** Every semantically UNSAT CNF has an accepted
exhaustive certificate consisting of the full assignment space.
-/
theorem unsat_certificate_exists {n : ℕ} (f : CNF n)
    (hunsat : ¬ IsSAT f) :
    ∃ cert : UnsatCertificate n, checkUnsatCertificate f cert = true := by
  refine ⟨⟨Finset.univ⟩, ?_⟩
  apply of_decide_eq_true
  constructor
  · intro a ha
    exact Finset.mem_univ a
  · intro a ha
    cases h : checkWitness f a with
    | false => rfl
    | true => exact (hunsat ⟨a, h⟩).elim

/-- The explicit exhaustive certificate contains exactly 2^n assignments. -/
theorem unsat_certificate_assignment_count (n : ℕ) :
    (Finset.univ : Finset (Assignment n)).card = 2 ^ n := by
  simp [Assignment, Fintype.card_fun]

end SAT
end Complexity
end M311
