import Mathlib

/-!
Ashlynn NSIS / M-311: remaining proof architecture draft.
The remaining sorry markers are explicit open obligations, not completed proofs.
-/

namespace AshlynnNSIS

namespace PolynomialBridge
abbrev F2 := ZMod 2
abbrev BoolAssignment (n : Nat) := Fin n → F2

theorem boolean_idempotent (x : F2) : x * x = x := by
  fin_cases x <;> norm_num

theorem field_equation_vanishes (x : F2) : x * x + x = 0 := by
  fin_cases x <;> norm_num
end PolynomialBridge

namespace GroebnerContract
variable {R : Type} [CommRing R]

structure GroebnerCertificate (generators : Finset R) where
  basis : Finset R
  sameIdeal :
    Ideal.span (basis : Set R) =
    Ideal.span (generators : Set R)
  unitCriterion :
    (1 : R) ∈ Ideal.span (basis : Set R) ↔
      (1 : R) ∈ Ideal.span (generators : Set R)

theorem groebner_preserves_unit
    (G : Finset R) (C : GroebnerCertificate G) :
    (1 : R) ∈ Ideal.span (G : Set R) ↔
      (1 : R) ∈ Ideal.span (C.basis : Set R) := by
  rw [← C.sameIdeal]
end GroebnerContract

namespace Buchberger
structure State where
  basisSize : Nat
  pendingPairs : Nat
  processedPairs : Nat

def Step (s t : State) : Prop :=
  t.pendingPairs + 1 = s.pendingPairs ∧
  t.processedPairs = s.processedPairs + 1

def Complete (s : State) : Prop := s.pendingPairs = 0

theorem pending_pairs_decrease
    (s t : State) (h : Step s t) :
    t.pendingPairs < s.pendingPairs := by
  obtain ⟨hdec, _⟩ := h
  omega

/-- Conditional queue-depletion contract. The actual Buchberger update must
still be shown to satisfy the one-pair-decrease hypothesis. -/
theorem finite_pair_processing
    (initial : State)
    (run : Nat → State)
    (hstart : run 0 = initial)
    (hstep : ∀ k, (run k).pendingPairs > 0 →
      Step (run k) (run (k+1))) :
    ∃ k ≤ initial.pendingPairs, Complete (run k) := by
  have hidentity : ∀ t, t ≤ initial.pendingPairs →
      (run t).pendingPairs + t = initial.pendingPairs := by
    intro t
    induction t with
    | zero =>
        intro _
        simp [hstart]
    | succ t ih =>
        intro ht
        have ht' : t ≤ initial.pendingPairs := by omega
        have hprev := ih ht'
        have hpos : (run t).pendingPairs > 0 := by omega
        obtain ⟨hdec, _⟩ := hstep t hpos
        have hnext : (run (t + 1)).pendingPairs + (t + 1) =
            initial.pendingPairs := by omega
        simpa [Nat.succ_eq_add_one] using hnext
  refine ⟨initial.pendingPairs, le_rfl, ?_⟩
  have hzero := hidentity initial.pendingPairs le_rfl
  exact Nat.eq_zero_of_add_eq_left hzero
end Buchberger

namespace PopulationProgress
structure Dynamics (State : Type) where
  rank : State → Nat
  solved : State → Prop
  next : State → State

def StrictProgress {State : Type} (D : Dynamics State) : Prop :=
  ∀ s, ¬ D.solved s → D.rank (D.next s) < D.rank s

theorem no_infinite_strict_progress
    {State : Type} (D : Dynamics State)
    (hprogress : StrictProgress D)
    (initial : State)
    (orbit : Nat → State)
    (hstart : orbit 0 = initial)
    (hstep : ∀ k, ¬ D.solved (orbit k) →
      orbit (k+1) = D.next (orbit k)) :
    ∃ k ≤ D.rank initial, D.solved (orbit k) := by
  classical
  induction hRank : D.rank initial using Nat.strong_induction_on generalizing initial with
  | h r ih =>
      by_cases hs : D.solved initial
      · exact ⟨0, Nat.zero_le _, by simpa [hstart] using hs⟩
      · have hnextRank : D.rank (D.next initial) < r := by
          simpa [hRank] using hprogress initial hs
        let shifted : Nat → State := fun k => orbit (k + 1)
        have hshiftStart : shifted 0 = D.next initial := by
          simp [shifted, hstart, hstep 0 hs]
        have hshiftStep : ∀ k, ¬ D.solved (shifted k) →
            shifted (k + 1) = D.next (shifted k) := by
          intro k hk
          simpa [shifted, Nat.add_assoc] using hstep (k + 1) hk
        obtain ⟨k, hk, hsolved⟩ :=
          ih (D.rank (D.next initial)) hnextRank (D.next initial)
            shifted hshiftStart hshiftStep
        refine ⟨k + 1, ?_, ?_⟩
        · omega
        · simpa [shifted, Nat.add_assoc] using hsolved
end PopulationProgress

namespace FinalTheorem
variable {Formula State : Type}

def iterate (next : State → State) : Nat → State → State
  | 0, s => s
  | k + 1, s => iterate next k (next s)

structure VerifiedM311 (Formula State : Type) where
  initial : Formula → State
  next : State → State
  solved : State → Prop
  rank : State → Nat
  decode : State → Option (List Bool)
  accepts : Formula → List Bool → Prop
  progress :
    ∀ (f : Formula) (s : State), ¬ solved s → rank (next s) < rank s
  soundness :
    ∀ f s w, decode s = some w → accepts f w
  reachability :
    ∀ (f : Formula), (∃ w, accepts f w) →
      ∃ k w, solved (iterate next k (initial f)) ∧
        decode (iterate next k (initial f)) = some w ∧ accepts f w

theorem sat_reaches_verified
    (D : VerifiedM311 Formula State)
    (f : Formula)
    (hsat : ∃ w, D.accepts f w) :
    ∃ k w,
      D.decode (iterate D.next k (D.initial f)) = some w ∧
        D.accepts f w := by
  obtain ⟨k, w, _hsolved, hdecode, haccept⟩ :=
    D.reachability f hsat
  exact ⟨k, w, hdecode, haccept⟩
end FinalTheorem

end AshlynnNSIS
