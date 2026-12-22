import Mathlib

/-!
Ashlynn NSIS / M-311: remaining proof architecture draft.
All finite-descent contracts in this module are proved directly.
-/

namespace AshlynnNSIS

namespace PolynomialBridge
abbrev F2 := ZMod 2
abbrev BoolAssignment (n : Nat) := Fin n → F2

theorem boolean_idempotent (x : F2) : x * x = x := by
  fin_cases x <;> norm_num

theorem field_equation_vanishes (x : F2) : x * x + x = 0 := by
  rw [boolean_idempotent]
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
  have aux : ∀ p, ∀ (s : State) (r : Nat → State),
      r 0 = s →
      s.pendingPairs = p →
      (∀ k, (r k).pendingPairs > 0 → Step (r k) (r (k+1))) →
      ∃ k ≤ p, Complete (r k) := by
    intro p
    induction p using Nat.strong_induction_on with
    | h p ih =>
        intro s r hstart hp hstep
        by_cases hz : s.pendingPairs = 0
        · exact ⟨0, Nat.zero_le _, by simpa [Complete, hstart] using hz⟩
        · have hpos : s.pendingPairs > 0 := Nat.pos_of_ne_zero hz
          have hfirst := hstep 0 (by simpa [hstart] using hpos)
          have hq : (r 1).pendingPairs < p := by
            have heq : (r 1).pendingPairs + 1 = p := by
              simpa [hstart, hp] using hfirst.1
            omega
          let shifted : Nat → State := fun k => r (k+1)
          have hshift : ∀ k, (shifted k).pendingPairs > 0 →
              Step (shifted k) (shifted (k+1)) := by
            intro k hk
            simpa [shifted, Nat.add_assoc] using hstep (k+1) hk
          obtain ⟨k, hk, hdone⟩ :=
            ih (r 1).pendingPairs hq (r 1) shifted rfl rfl hshift
          exact ⟨k+1, by omega, by simpa [shifted] using hdone⟩
  exact aux initial.pendingPairs initial run hstart rfl hstep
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
  have aux : ∀ r, ∀ (s : State) (o : Nat → State),
      o 0 = s →
      D.rank s = r →
      (∀ k, ¬ D.solved (o k) → o (k+1) = D.next (o k)) →
      ∃ k ≤ r, D.solved (o k) := by
    intro r
    induction r using Nat.strong_induction_on with
    | h r ih =>
        intro s o hstart hrank hstep
        by_cases hdone : D.solved s
        · exact ⟨0, Nat.zero_le _, by simpa [hstart] using hdone⟩
        · have hfirst := hstep 0 hdone
          have hq : D.rank (o 1) < r := by
            rw [hfirst, hstart, hrank]
            exact hprogress s hdone
          let shifted : Nat → State := fun k => o (k+1)
          have hshift : ∀ k, ¬ D.solved (shifted k) →
              shifted (k+1) = D.next (shifted k) := by
            intro k hk
            simpa [shifted, Nat.add_assoc] using hstep (k+1) hk
          obtain ⟨k, hk, hdone⟩ :=
            ih (D.rank (o 1)) hq (o 1) shifted rfl rfl hshift
          exact ⟨k+1, by omega, by simpa [shifted] using hdone⟩
  exact aux (D.rank initial) initial orbit hstart rfl hstep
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
