import M311_Bitcoin_TargetBlind_Scheduler
import M311_Bitcoin_Boolean_State

/-!
# M-311 Bitcoin finite-agent partition and conditional search completeness

The logical population is represented by indexed states, not by claiming that
77 trillion operating-system processes are running. Each logical state is
assigned to exactly one of 1..1000 physical workers. The nonce scan below is
an exhaustive finite scan for one fixed 80-byte header template.

The conditional theorem says: if at least one nonce in this fixed template's
32-bit nonce domain passes the supplied Boolean consensus checker, the
exhaustive scan returns a passing nonce. It does not prove that such a nonce
exists for every template, nor does it prove a SHA-256d refinement or a
polynomial-time mining advantage.
-/

namespace M311
namespace Bitcoin
namespace AgentCompleteness

open Population
open TargetBlind
open BooleanState

/-- The owner map induces a worker partition of the full logical population. -/
def workerPartition (workerCount : Nat) (hpos : 0 < workerCount)
    (worker : Fin workerCount) : Set LogicalAgent :=
  { i | physicalOwner workerCount hpos i = worker }

/-- Every logical agent belongs to at least one worker partition. -/
theorem logical_population_covered
    (workerCount : Nat) (hpos : 0 < workerCount)
    (i : LogicalAgent) :
    ∃ worker : Fin workerCount, i ∈ workerPartition workerCount hpos worker := by
  exact ⟨physicalOwner workerCount hpos i, rfl⟩

/-- Every logical agent belongs to exactly one worker partition. -/
theorem logical_population_unique_owner
    (workerCount : Nat) (hpos : 0 < workerCount)
    (i : LogicalAgent) :
    ∃! worker : Fin workerCount,
      i ∈ workerPartition workerCount hpos worker := by
  refine ⟨physicalOwner workerCount hpos i, rfl, ?_⟩
  intro worker hw
  exact hw.symm

/-- Distinct workers' logical partitions are disjoint. -/
theorem worker_partitions_disjoint
    (workerCount : Nat) (hpos : 0 < workerCount)
    (w₁ w₂ : Fin workerCount) (hne : w₁ ≠ w₂) :
    Disjoint (workerPartition workerCount hpos w₁)
      (workerPartition workerCount hpos w₂) := by
  apply Set.disjoint_left.mpr
  intro i hi₁ hi₂
  exact hne (hi₁.symm.trans hi₂)

/-- The complete ordered list of all 2^32 nonce values for one fixed template. -/
def exhaustiveNonceOrder : List Nonce := List.finRange nonceSpace

/-- Every nonce in the 32-bit domain occurs in the exhaustive scan order. -/
theorem nonce_occurs_in_exhaustive_order (n : Nonce) :
    n ∈ exhaustiveNonceOrder := by
  simp [exhaustiveNonceOrder]

/-- A transparent executable left-to-right Boolean scan. -/
def findValid {α : Type} (valid : α → Bool) : List α → Option α
  | [] => none
  | x :: xs => if valid x then some x else findValid valid xs

/-- If a list contains a passing item, the scan returns some passing item. -/
theorem findValid_complete {α : Type} (valid : α → Bool) :
    ∀ (xs : List α) (x : α),
      x ∈ xs → valid x = true →
      ∃ found, findValid valid xs = some found ∧ valid found = true := by
  intro xs
  induction xs with
  | nil =>
      intro x hx _
      simp at hx
  | cons a as ih =>
      intro x hx hxvalid
      cases hpa : valid a with
      | true =>
          exact ⟨a, by simp [findValid, hpa], hpa⟩
      | false =>
          have hx' : x ∈ as := by
            simp only [List.mem_cons] at hx
            rcases hx with hhead | htail
            · subst x
              rw [hpa] at hxvalid
              cases hxvalid
            · exact htail
          obtain ⟨found, hfound, hfoundValid⟩ := ih x hx' hxvalid
          exact ⟨found, by simp [findValid, hpa, hfound], hfoundValid⟩

/-- Construct the Boolean candidate corresponding to a nonce for a fixed
    header template and fixed controller state. -/
def nonceCandidate (headerForNonce : Nonce → HeaderBits)
    (controller : Entry11.FrequencyState) (n : Nonce) : CandidateState :=
  { header := headerForNonce n, controller := controller }

/-- The actual Boolean acceptance condition for a nonce in the fixed template. -/
noncomputable def acceptedNonce (sha256d : SHA256dBits) (target : Nat)
    (headerForNonce : Nonce → HeaderBits)
    (controller : Entry11.FrequencyState) (n : Nonce) : Bool :=
  evalCandidate sha256d target (nonceCandidate headerForNonce controller n)

/-- The target-blind nonce order is fixed independently of the target and hash.
    The predicate is consulted only when each nonce is evaluated. -/
noncomputable def findAcceptedNonce (sha256d : SHA256dBits) (target : Nat)
    (headerForNonce : Nonce → HeaderBits)
    (controller : Entry11.FrequencyState) : Option Nonce :=
  findValid (acceptedNonce sha256d target headerForNonce controller)
    exhaustiveNonceOrder

/-- CONDITIONAL BLOCK-FINDING COMPLETENESS:
    if any nonce in the complete 32-bit domain passes the Boolean consensus
    checker for this fixed header template, exhaustive scanning finds a passing
    nonce. The returned nonce is sound by the Boolean checker contract. -/
theorem conditional_nonce_finding_complete
    (sha256d : SHA256dBits) (target : Nat)
    (headerForNonce : Nonce → HeaderBits)
    (controller : Entry11.FrequencyState)
    (witness : Nonce)
    (hwitness : acceptedNonce sha256d target headerForNonce controller witness = true) :
    ∃ found,
      findAcceptedNonce sha256d target headerForNonce controller = some found ∧
      acceptedNonce sha256d target headerForNonce controller found = true := by
  exact findValid_complete
    (acceptedNonce sha256d target headerForNonce controller)
    exhaustiveNonceOrder witness
    (nonce_occurs_in_exhaustive_order witness) hwitness

/-- Any returned nonce satisfies the full Boolean candidate acceptance contract. -/
theorem returned_nonce_is_accepted
    (sha256d : SHA256dBits) (target : Nat)
    (headerForNonce : Nonce → HeaderBits)
    (controller : Entry11.FrequencyState)
    (found : Nonce)
    (hfound :
      acceptedNonce sha256d target headerForNonce controller found = true) :
    CandidateValid sha256d target
      (nonceCandidate headerForNonce controller found) := by
  exact (evalCandidate_correct sha256d target
    (nonceCandidate headerForNonce controller found)).mp hfound

end AgentCompleteness
end Bitcoin
end M311
