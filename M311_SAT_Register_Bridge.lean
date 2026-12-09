import M311_SAT_Witness_Verifier
import M311_SAT_Scalable_Register

/-!
# M-311 register-to-CNF semantic bridge

This closes the representation boundary: arbitrary register banks are decoded
to Boolean assignments, and CNF acceptance is exactly the independent SAT
witness checker. SAT and UNSAT are both characterized over the full register
space. This is a semantic completeness theorem, not a polynomial-time
reachability algorithm.
-/

namespace M311
namespace Complexity
namespace SAT
namespace RegisterBridge

open Scalable

/-- Evaluate a CNF on the Boolean assignment decoded from an M-311 bank. -/
def checkRegisterBank {n : ℕ} (f : CNF n) (s : RegisterBank n) : Bool :=
  checkWitness f (decodeAssignment s)

/-- Register-bank evaluation is exactly the ordinary witness checker. -/
theorem checkRegisterBank_eq {n : ℕ} (f : CNF n)
    (s : RegisterBank n) :
    checkRegisterBank f s = checkWitness f (decodeAssignment s) := rfl

/-- A bank encoding a Boolean assignment preserves its verifier result. -/
theorem check_encoded_assignment {n : ℕ} (f : CNF n)
    (a : Assignment n) :
    checkRegisterBank f (encodeAssignment a) = checkWitness f a := by
  simp [checkRegisterBank, decode_encode_assignment]

/-- SAT expressed over M-311 register banks. -/
def RegisterSAT {n : ℕ} (f : CNF n) : Prop :=
  ∃ s : RegisterBank n, checkRegisterBank f s = true

/-- Register-space SAT is equivalent to ordinary witness SAT. -/
theorem registerSAT_iff_IsSAT {n : ℕ} (f : CNF n) :
    RegisterSAT f ↔ IsSAT f := by
  constructor
  · rintro ⟨s, hs⟩
    exact ⟨decodeAssignment s, hs⟩
  · rintro ⟨a, ha⟩
    refine ⟨encodeAssignment a, ?_⟩
    exact check_encoded_assignment f a ▸ ha

/-- UNSAT means every possible M-311 register bank is rejected. -/
def RegisterUNSAT {n : ℕ} (f : CNF n) : Prop :=
  ∀ s : RegisterBank n, checkRegisterBank f s = false

/-- Exact SAT/UNSAT dichotomy for the complete register-bank space. -/
theorem registerUNSAT_iff_not_IsSAT {n : ℕ} (f : CNF n) :
    RegisterUNSAT f ↔ ¬ IsSAT f := by
  constructor
  · intro h hs
    rcases (registerSAT_iff_IsSAT f).mpr hs with ⟨s, hs⟩
    rw [h s] at hs
    cases hs
  · intro h s
    cases he : checkRegisterBank f s with
    | false => rfl
    | true =>
      exact False.elim (h ((registerSAT_iff_IsSAT f).mp ⟨s, he⟩))

/-- The bank has exactly n register positions. -/
theorem register_position_count (n : ℕ) :
    Fintype.card (Fin n) = n := by
  exact Fintype.card_fin n

/-- The full register-bank state space has exactly (P*)^n states. -/
theorem register_bank_cardinality (n : ℕ) :
    Fintype.card (RegisterBank n) = pStar ^ n := by
  simp [RegisterBank, Fintype.card_fun]

/--
The bridge is complete over the entire finite register domain. This does not
give an efficient method for finding a satisfying bank or proving that none
exists; the domain has (P*)^n possible banks.
-/
theorem register_domain_is_finite (n : ℕ) :
    Fintype.card (RegisterBank n) = pStar ^ n :=
  register_bank_cardinality n


/-- A total finite decision procedure over the complete M-311 bank domain. -/
def registerBankDecision {n : ℕ} (f : CNF n) : Bool :=
  ((Finset.univ : Finset (RegisterBank n)).toList).any
    (fun s => checkRegisterBank f s)

/-- The register-native exhaustive procedure is sound and complete for SAT. -/
theorem registerBankDecision_correct {n : ℕ} (f : CNF n) :
    registerBankDecision f = true ↔ IsSAT f := by
  simp only [registerBankDecision, List.any_eq_true, List.mem_toList,
    Finset.mem_univ, true_and]
  constructor
  · rintro ⟨s, hs⟩
    exact (registerSAT_iff_IsSAT f).mp ⟨s, hs⟩
  · rintro ⟨a, ha⟩
    exact ⟨encodeAssignment a, check_encoded_assignment f a ▸ ha⟩

/-- NO from the register-native procedure is a complete UNSAT result. -/
theorem registerBankDecision_no_iff {n : ℕ} (f : CNF n) :
    registerBankDecision f = false ↔ ¬ IsSAT f := by
  constructor
  · intro h hsat
    have ht : registerBankDecision f = true :=
      (registerBankDecision_correct f).2 hsat
    rw [h] at ht
    cases ht
  · intro h
    cases he : registerBankDecision f with
    | false => rfl
    | true =>
      exact False.elim (h ((registerBankDecision_correct f).1 he))

/--
The register-native decision procedure ranges over (P*)^n banks. This is a
finite total decision construction, but its explicit domain cardinality is
exponential in n and therefore does not establish polynomial-time SAT.
-/
theorem registerBankDecision_domain_size {n : ℕ} (f : CNF n) :
    Fintype.card (RegisterBank n) = pStar ^ n :=
  register_bank_cardinality n

end RegisterBridge
end SAT
end Complexity
end M311
