import Mathlib

/-!
Ashlynn NSIS / M-311 — exact Darwinistic multiobjective survival order.

Clause fitness, additive-IHO coupling energy, certified top-eigenspace
alignment, and certified eigenvalue-separation margin are co-primary Pareto
survival dimensions. Spectral information is not a post-hoc tie-break after
clause fitness has already selected a winner. Genuine trade-offs remain
nondominated and can survive. SAT acceptance remains the independent
original-CNF verifier's responsibility.
-/

namespace AshlynnNSIS.M311DarwinisticRanking

/-- A rational spectral score with an exact normalized [0,1] certificate. -/
structure CertifiedScore where
  value : ℚ
  nonnegative : 0 ≤ value
  atMostOne : value ≤ 1

/-- Certified spectral profile: candidate alignment and top-eigenvalue
    separation. Both values are exact rational lower bounds. -/
structure CertifiedSpectralProfile where
  alignment : CertifiedScore
  separation : CertifiedScore

/-- Exact fitness coordinates used by Darwinistic population survival. -/
structure Fitness where
  violations : Nat
  couplingEnergy : Nat
  spectral : Option CertifiedSpectralProfile

def alignmentScore (f : Fitness) : ℚ :=
  match f.spectral with
  | some profile => profile.alignment.value
  | none => -1

def separationScore (f : Fitness) : ℚ :=
  match f.spectral with
  | some profile => profile.separation.value
  | none => -1

/-- Pareto dominance: no worse in clause violations or IHO energy, and no
    worse in either certified spectral objective, with at least one strict gain. -/
def dominates (a b : Fitness) : Prop :=
  a.violations ≤ b.violations ∧
  a.couplingEnergy ≤ b.couplingEnergy ∧
  alignmentScore b ≤ alignmentScore a ∧
  separationScore b ≤ separationScore a ∧
  (a.violations < b.violations ∨
   a.couplingEnergy < b.couplingEnergy ∨
   alignmentScore b < alignmentScore a ∨
   separationScore b < separationScore a)

theorem alignment_advantage_is_survival_dominance
    (a b : Fitness)
    (hV : a.violations = b.violations)
    (hE : a.couplingEnergy = b.couplingEnergy)
    (hA : alignmentScore b < alignmentScore a)
    (hS : separationScore a = separationScore b) :
    dominates a b := by
  unfold dominates
  exact ⟨by omega, by omega, le_of_lt hA, by rw [hS],
    Or.inr (Or.inr (Or.inl hA))⟩

theorem separation_advantage_is_survival_dominance
    (a b : Fitness)
    (hV : a.violations = b.violations)
    (hE : a.couplingEnergy = b.couplingEnergy)
    (hA : alignmentScore a = alignmentScore b)
    (hS : separationScore b < separationScore a) :
    dominates a b := by
  unfold dominates
  exact ⟨by omega, by omega, by rw [hA], le_of_lt hS,
    Or.inr (Or.inr (Or.inr hS))⟩

theorem clause_advantage_is_survival_dominance
    (a b : Fitness)
    (hV : a.violations < b.violations)
    (hE : a.couplingEnergy = b.couplingEnergy)
    (hA : alignmentScore a = alignmentScore b)
    (hS : separationScore a = separationScore b) :
    dominates a b := by
  unfold dominates
  exact ⟨Nat.le_of_lt hV, by omega, by rw [hA], by rw [hS], Or.inl hV⟩

theorem energy_advantage_is_survival_dominance
    (a b : Fitness)
    (hV : a.violations = b.violations)
    (hE : a.couplingEnergy < b.couplingEnergy)
    (hA : alignmentScore a = alignmentScore b)
    (hS : separationScore a = separationScore b) :
    dominates a b := by
  unfold dominates
  exact ⟨by omega, Nat.le_of_lt hE, by rw [hA], by rw [hS],
    Or.inr (Or.inl hE)⟩

theorem spectral_clause_tradeoff_is_nondominated
    (a b : Fitness)
    (hV : b.violations < a.violations)
    (hE : a.couplingEnergy = b.couplingEnergy)
    (hA : alignmentScore b < alignmentScore a)
    (hS : separationScore a = separationScore b) :
    ¬ dominates a b ∧ ¬ dominates b a := by
  constructor
  · intro h
    have hv := h.1
    omega
  · intro h
    have ha := h.2.2.1
    linarith

theorem dominates_irrefl (a : Fitness) : ¬ dominates a a := by
  intro h
  rcases h with ⟨_, _, _, _, hstrict⟩
  rcases hstrict with hv | he | ha | hs
  · exact (Nat.lt_irrefl _ hv)
  · exact (Nat.lt_irrefl _ he)
  · exact (lt_irrefl _ ha)
  · exact (lt_irrefl _ hs)

end AshlynnNSIS.M311DarwinisticRanking
