import Mathlib

/-!
Ashlynn NSIS / M-311: remaining proof architecture draft.
The finite-descent contracts in this module are now discharged by explicit induction proofs.
-/

namespace AshlynnNSIS

namespace PolynomialBridge
abbrev F2 := ZMod 2
abbrev BoolAssignment (n : Nat) := Fin n → F2

theorem boolean_idempotent (x : F2) : x * x = x := by
  fin_cases x <;> simp [F2, ZMod.natCast_self]

theorem field_equation_vanishes (x : F2) : x * x + x = 0 := by
  rw [boolean_idempotent x]
  have htwo : (2 : F2) = 0 := by
    simpa [F2] using (ZMod.natCast_self 2)
  calc
    x + x = (2 : F2) * x := (two_mul x).symm
    _ = 0 := by simp [htwo]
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
  have aux : ∀ m k, (run k).pendingPairs = m →
      ∃ j ≤ m, Complete (run (k + j)) := by
    intro m
    induction m using Nat.strong_induction_on with
    | h m ih =>
        intro k hcount
        by_cases hzero : m = 0
        · have hcount0 : (run k).pendingPairs = 0 := by omega
          refine ⟨0, by omega, ?_⟩
          simpa [Complete] using hcount0
        · have hpos : (run k).pendingPairs > 0 := by omega
          have hs := hstep k hpos
          rcases hs with ⟨hdec, _⟩
          have hnext : (run (k + 1)).pendingPairs = m - 1 := by
            omega
          have hlt : m - 1 < m := by omega
          obtain ⟨j, hj, hdone⟩ := ih (m - 1) hlt (k + 1) hnext
          refine ⟨j + 1, ?_, ?_⟩
          · omega
          · have hindex : k + (j + 1) = (k + 1) + j := by omega
            rw [hindex]
            exact hdone
  have hcount : (run 0).pendingPairs = initial.pendingPairs := by
    rw [hstart]
  obtain ⟨k, hk, hdone⟩ := aux initial.pendingPairs 0 hcount
  refine ⟨k, ?_, ?_⟩
  · simpa using hk
  · simpa using hdone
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
  have aux : ∀ m k, D.rank (orbit k) = m →
      ∃ j ≤ m, D.solved (orbit (k + j)) := by
    intro m
    induction m using Nat.strong_induction_on with
    | h m ih =>
        intro k hcount
        by_cases hsolved : D.solved (orbit k)
        · exact ⟨0, by omega, by simpa using hsolved⟩
        · have hdrop := hprogress (orbit k) hsolved
          have hnextEq := hstep k hsolved
          have hnext : D.rank (orbit (k + 1)) < m := by
            rw [hnextEq]
            simpa [hcount] using hdrop
          obtain ⟨j, hj, hdone⟩ :=
            ih (D.rank (orbit (k + 1))) hnext (k + 1) rfl
          refine ⟨j + 1, ?_, ?_⟩
          · omega
          · have hindex : k + (j + 1) = (k + 1) + j := by omega
            rw [hindex]
            exact hdone
  have hcount : D.rank (orbit 0) = D.rank initial := by
    rw [hstart]
  obtain ⟨k, hk, hdone⟩ := aux (D.rank initial) 0 hcount
  refine ⟨k, ?_, ?_⟩
  · simpa using hk
  · simpa using hdone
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
    ∀ f, (∃ w, accepts f w) →
      ∃ k, solved (iterate next k (initial f))

theorem sat_reaches_verified
    (D : VerifiedM311 Formula State)
    (f : Formula)
    (hsat : ∃ w, D.accepts f w)
    (hreadout : ∀ s, D.solved s → ∃ w, D.decode s = some w) :
    ∃ k w,
      D.decode (iterate D.next k (D.initial f)) = some w ∧
        D.accepts f w := by
  obtain ⟨k, hk⟩ := D.reachability f hsat
  obtain ⟨w, hw⟩ := hreadout _ hk
  exact ⟨k, w, hw, D.soundness f _ w hw⟩
end FinalTheorem

end AshlynnNSIS
