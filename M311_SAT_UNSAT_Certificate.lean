import M311_SAT_Witness_Verifier

/-!
# Independently checked UNSAT certificates

A certificate is a finite set of assignments. The checker accepts only when
the certificate covers every Boolean assignment and the independent CNF
witness checker rejects every assignment in it.

This gives a genuine, independently checkable UNSAT certificate with a
kernel-checked soundness/completeness theorem. The canonical certificate is
the full assignment space, so its size is 2^n. This module deliberately does
not claim a polynomial-size UNSAT certificate or a polynomial-time SAT
decision procedure.
-/

namespace M311
namespace Complexity
namespace SAT

/-- An UNSAT certificate records a set of assignments claimed to cover all
    Boolean states. -/
abbrev UnsatCertificate (n : ℕ) := Finset (Assignment n)

/-- The independent certificate checker: every assignment must occur in the
    certificate and must be rejected by the SAT witness checker. -/
def checkUnsatCertificate {n : ℕ} (f : CNF n)
    (cert : UnsatCertificate n) : Bool :=
  decide (∀ a : Assignment n,
    a ∈ cert ∧ checkWitness f a = false)

/-- Soundness: an accepted coverage certificate proves that no satisfying
    assignment exists. -/
theorem unsat_certificate_sound {n : ℕ} (f : CNF n)
    (cert : UnsatCertificate n)
    (h : checkUnsatCertificate f cert = true) : ¬ IsSAT f := by
  intro hsat
  have hcovered : ∀ a : Assignment n,
      a ∈ cert ∧ checkWitness f a = false := of_decide_eq_true h
  rcases hsat with ⟨a, ha⟩
  have hfalse := (hcovered a).2
  simp [ha] at hfalse

/-- Completeness: every UNSAT formula has a certificate accepted by the
    checker. The canonical certificate is the full finite assignment space. -/
theorem unsat_certificate_complete {n : ℕ} (f : CNF n)
    (hunsat : ¬ IsSAT f) :
    checkUnsatCertificate f (Finset.univ : UnsatCertificate n) = true := by
  have hprop : ∀ a : Assignment n,
      a ∈ (Finset.univ : Finset (Assignment n)) ∧ checkWitness f a = false := by
    intro a
    constructor
    · simp
    · have hnot : checkWitness f a ≠ true := by
        intro ha
        exact hunsat ⟨a, ha⟩
      cases hcheck : checkWitness f a with
      | false => rfl
      | true => exact False.elim (hnot hcheck)
  change decide (∀ a : Assignment n,
    a ∈ (Finset.univ : Finset (Assignment n)) ∧ checkWitness f a = false) = true
  exact decide_eq_true_eq.mpr hprop

/-- Exact certificate theorem: an accepted certificate exists iff the input
    formula is UNSAT. -/
theorem unsat_iff_has_checked_certificate {n : ℕ} (f : CNF n) :
    ¬ IsSAT f ↔
      ∃ cert : UnsatCertificate n,
        checkUnsatCertificate f cert = true := by
  constructor
  · intro h
    exact ⟨Finset.univ, unsat_certificate_complete f h⟩
  · rintro ⟨cert, hcert⟩
    exact unsat_certificate_sound f cert hcert

/-- The canonical complete certificate contains exactly 2^n assignments.
    This explicitly records the current certificate-size limitation. -/
theorem canonical_unsat_certificate_cardinality (n : ℕ) :
    Fintype.card (Assignment n) = 2 ^ n := by
  simp [Assignment, Fintype.card_fun]

end SAT
end Complexity
end M311
