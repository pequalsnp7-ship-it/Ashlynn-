import M311_Coordinated_Resonance_Escape
import M311_Potential_Bounded_Progress

/-!
# Bounded pair-resonance candidate family

This module adds a deterministic, polynomial-size family of coordinated
two-coordinate population perturbations. It is a concrete extension of the
one-bit controller and includes the previously certified positive-energy
trap as a regression test.

It does NOT claim that two-coordinate moves suffice for arbitrary 3-SAT.
The universal escape theorem remains open. The purpose here is to replace
an assumed helpful move with an explicit candidate-generation rule whose
candidate count is bounded by K*n^2.
-/

namespace M311
namespace CoupledPopulation

variable {n K : ℕ}

/-- Every ordered population/member-coordinate pair slot, before removing
duplicates and the diagonal. -/
def allPairSlots : List (Fin K × Fin n × Fin n) :=
  (List.finRange K).flatMap fun r =>
    (List.finRange n).flatMap fun i =>
      (List.finRange n).map fun j => (r, i, j)

/-- Canonical pair candidates: each member and each strictly increasing
coordinate pair occurs once. -/
def candidatePairMoves : List (Fin K × Fin n × Fin n) :=
  (allPairSlots (n := n) (K := K)).filter fun q =>
    decide (q.2.1.val < q.2.2.val)

/-- The raw pair-slot domain has exactly K*n*n entries. -/
theorem allPairSlots_length :
    (allPairSlots (n := n) (K := K)).length = K * n * n := by
  simp [allPairSlots, Nat.mul_assoc]

/-- Filtering to canonical unordered pairs cannot increase the candidate
count. Thus pair candidate generation has an explicit O(K*n^2) domain. -/
theorem candidatePairMoves_length_le :
    (candidatePairMoves (n := n) (K := K)).length ≤ K * n * n := by
  unfold candidatePairMoves
  exact Nat.le_trans (List.length_filter_le _ _)
    (Nat.le_of_eq (allPairSlots_length (n := n) (K := K)))

/-- Flip two distinct coordinates of one population member simultaneously. -/
def flipPairMember (X : Population n K) (r : Fin K)
    (i j : Fin n) : Population n K :=
  fun s k =>
    if s = r ∧ (k = i ∨ k = j) then !(X s k) else X s k

/-- The exact information-Lagrangian filter over the bounded pair family. -/
def admissiblePairMoves (X : Population n K)
    (f : M311.Complexity.SAT.CNF n) :
    List (Fin K × Fin n × Fin n) :=
  (candidatePairMoves (n := n) (K := K)).filter fun q =>
    decide
      (informationLagrangian
          (flipPairMember X q.1 q.2.1 q.2.2) f <
        informationLagrangian X f)

/-- Deterministic coordinated transition: take the first admissible
two-coordinate resonance move, or remain at the current state. -/
def pairCoupledStep (X : Population n K)
    (f : M311.Complexity.SAT.CNF n) : Population n K :=
  match admissiblePairMoves X f with
  | [] => X
  | (r, i, j) :: _ => flipPairMember X r i j

/-- Every accepted pair transition strictly decreases the exact integer
Information-Lagrangian. -/
theorem pairCoupledStep_decreases (X : Population n K)
    (f : M311.Complexity.SAT.CNF n)
    (h : admissiblePairMoves X f ≠ []) :
    informationLagrangian (pairCoupledStep X f) f <
      informationLagrangian X f := by
  unfold pairCoupledStep at *
  cases hm : admissiblePairMoves X f with
  | nil => exact False.elim (h hm)
  | cons q qs =>
      rcases q with ⟨r, i, j⟩
      have hmem : (r, i, j) ∈ admissiblePairMoves X f := by
        simp [hm]
      have hlt :
          informationLagrangian (flipPairMember X r i j) f <
            informationLagrangian X f :=
        of_decide_eq_true (List.mem_filter.mp hmem |>.2)
      exact hlt

/-- Pair-candidate generation itself has a polynomial-size upper bound,
independent of whether any candidate is accepted. -/
theorem admissiblePairMoves_length_le (X : Population n K)
    (f : M311.Complexity.SAT.CNF n) :
    (admissiblePairMoves X f).length ≤ K * n * n := by
  unfold admissiblePairMoves
  exact Nat.le_trans (List.length_filter_le _ _)
    candidatePairMoves_length_le



/-- The pair controller is non-increasing in the exact integer
Information-Lagrangian. If no pair is admissible, it holds the state and
the potential is unchanged; otherwise the selected pair strictly lowers it. -/
theorem pairCoupledStep_nonincreasing (X : Population n K)
    (f : M311.Complexity.SAT.CNF n) :
    informationLagrangian (pairCoupledStep X f) f ≤
      informationLagrangian X f := by
  cases hm : admissiblePairMoves X f with
  | nil =>
      simp [pairCoupledStep, hm]
  | cons q qs =>
      have hne : admissiblePairMoves X f ≠ [] := by simp [hm]
      have hlt := pairCoupledStep_decreases X f hne
      exact Nat.le_of_lt (by simpa [pairCoupledStep, hm] using hlt)



/-- Orbit of the deterministic bounded pair-resonance controller. -/
def pairCoupledOrbit (X : Population n K)
    (f : M311.Complexity.SAT.CNF n) : ℕ → Population n K
  | 0 => X
  | t + 1 => pairCoupledStep (pairCoupledOrbit X f t) f

/-- If a pair transition changes the state, it must have selected an
admissible pair, and therefore strictly lowers the natural-valued
Information-Lagrangian. -/
theorem pairCoupledStep_drop_of_ne
    (X : Population n K) (f : M311.Complexity.SAT.CNF n)
    (hne : pairCoupledStep X f ≠ X) :
    informationLagrangian (pairCoupledStep X f) f <
      informationLagrangian X f := by
  by_cases hnil : admissiblePairMoves X f = []
  · apply False.elim
    apply hne
    simp [pairCoupledStep, hnil]
  · exact pairCoupledStep_decreases X f (by simpa using hnil)

/-- The pair controller reaches a fixed point within at most its initial
integer Information-Lagrangian value. This bounds total controller
transitions, including the final stationary check; it does not assert that
the fixed point has zero Boolean energy. -/
theorem pairCoupledStep_reaches_fixed_point_bounded
    (X : Population n K) (f : M311.Complexity.SAT.CNF n) :
    ∃ t, t ≤ informationLagrangian X f ∧
      pairCoupledStep (pairCoupledOrbit X f t) f =
        pairCoupledOrbit X f t := by
  obtain ⟨t, ht, hfixed⟩ :=
    M311.Complexity.SAT.PotentialBound.reaches_fixed_point_bounded
      (step := fun Y => pairCoupledStep Y f)
      (potential := fun Y => informationLagrangian Y f)
      X
      (by
        intro Y hne
        exact pairCoupledStep_drop_of_ne Y f hne)
  have horbit : ∀ k,
      pairCoupledOrbit X f k =
        M311.Complexity.SAT.PotentialBound.orbit
          (fun Y => pairCoupledStep Y f) X k := by
    intro k
    induction k with
    | zero => rfl
    | succ k ih =>
        simp [pairCoupledOrbit,
          M311.Complexity.SAT.PotentialBound.orbit, ih]
  rw [← horbit t] at hfixed
  exact ⟨t, ht, hfixed⟩



/-- Exact pair-stationarity: no candidate pair strictly lowers the
Information-Lagrangian. -/
def pairStationary (X : Population n K)
    (f : M311.Complexity.SAT.CNF n) : Prop :=
  admissiblePairMoves X f = []

/-- The deterministic pair controller holds exactly at pair-stationary
states. A selected candidate has distinct coordinates, so flipping it
cannot leave the Boolean population unchanged. -/
theorem pairCoupledStep_eq_self_iff_pairStationary
    (X : Population n K) (f : M311.Complexity.SAT.CNF n) :
    pairCoupledStep X f = X ↔ pairStationary X f := by
  constructor
  · intro hEq
    by_contra hnot
    have hne : admissiblePairMoves X f ≠ [] := by
      simpa [pairStationary] using hnot
    cases hm : admissiblePairMoves X f with
    | nil => exact hne hm
    | cons q qs =>
        rcases q with ⟨r, i, j⟩
        have hmem : (r, i, j) ∈ admissiblePairMoves X f := by
          simp [hm]
        have hcand : (r, i, j) ∈ candidatePairMoves (n := n) (K := K) :=
          (List.mem_filter.mp hmem).1
        have hltBool :
            decide (i.val < j.val) = true :=
          (List.mem_filter.mp hcand).2
        have hij : i.val < j.val := of_decide_eq_true hltBool
        have hflip : flipPairMember X r i j = X := by
          simpa [pairCoupledStep, hm] using hEq
        have hpoint := congrFun (congrFun hflip r) i
        have hbit : !(X r i) = X r i := by
          simpa [flipPairMember] using hpoint
        cases hval : X r i <;> simp [hval] at hbit
  · intro hstationary
    change admissiblePairMoves X f = [] at hstationary
    simp [pairCoupledStep, hstationary]

/-- The bounded orbit theorem lands at a state with no admissible pair
resonance transition, not merely at an informal equilibrium. -/
theorem pairCoupledOrbit_reaches_pairStationary
    (X : Population n K) (f : M311.Complexity.SAT.CNF n) :
    ∃ t, t ≤ informationLagrangian X f ∧
      pairStationary (pairCoupledOrbit X f t) f := by
  obtain ⟨t, ht, hfixed⟩ :=
    pairCoupledStep_reaches_fixed_point_bounded X f
  exact ⟨t, ht,
    (pairCoupledStep_eq_self_iff_pairStationary
      (pairCoupledOrbit X f t) f).mp hfixed⟩

end CoupledPopulation

namespace Complexity.SAT.PairResonanceRegression

open M311.CoupledPopulation
open M311.Complexity.SAT.GlobalReachabilityAudit

/-- The previously certified x/z coordinated escape is a member of the
new bounded pair-candidate family. -/
theorem certified_escape_is_pair_candidate :
    ((⟨0, by decide⟩ : Fin 1),
      (⟨0, by decide⟩ : Fin 3),
      (⟨2, by decide⟩ : Fin 3)) ∈
        candidatePairMoves (n := 3) (K := 1) := by
  apply List.mem_filter.mpr
  constructor
  · simp [candidatePairMoves, allPairSlots]
  · decide

/-- The generic pair-flip operation reproduces the already certified
coordinated escape state on the regression instance. -/
theorem pair_flip_matches_certified_escape :
    M311.CoupledPopulation.flipPairMember stationaryPopulation
        (⟨0, by decide⟩ : Fin 1)
        (⟨0, by decide⟩ : Fin 3)
        (⟨2, by decide⟩ : Fin 3) =
      M311.Complexity.SAT.CoordinatedResonance.escapeState := by
  rfl

/-- The bounded pair family admits the concrete escape transition and
strictly lowers the implemented Information-Lagrangian on this SAT trap. -/
theorem certified_escape_is_admissible :
    (admissiblePairMoves stationaryPopulation witnessFormula).length > 0 := by
  have hlt :
      informationLagrangian
          (flipPairMember stationaryPopulation
            (⟨0, by decide⟩ : Fin 1)
            (⟨0, by decide⟩ : Fin 3)
            (⟨2, by decide⟩ : Fin 3)) witnessFormula <
        informationLagrangian stationaryPopulation witnessFormula := by
    rw [pair_flip_matches_certified_escape]
    exact M311.Complexity.SAT.CoordinatedResonance.coordinated_move_strictly_lowers_lagrangian
  have hdec :
      decide
        (informationLagrangian
            (flipPairMember stationaryPopulation
              (⟨0, by decide⟩ : Fin 1)
              (⟨0, by decide⟩ : Fin 3)
              (⟨2, by decide⟩ : Fin 3)) witnessFormula <
          informationLagrangian stationaryPopulation witnessFormula) = true :=
    decide_eq_true hlt
  have hmem :
      ((⟨0, by decide⟩ : Fin 1),
        (⟨0, by decide⟩ : Fin 3),
        (⟨2, by decide⟩ : Fin 3)) ∈
          admissiblePairMoves stationaryPopulation witnessFormula := by
    apply List.mem_filter.mpr
    exact ⟨certified_escape_is_pair_candidate, hdec⟩
  have hne : admissiblePairMoves stationaryPopulation witnessFormula ≠ [] := by
    intro hnil
    rw [hnil] at hmem
    simp at hmem
  exact List.length_pos_iff.mpr hne

end Complexity.SAT.PairResonanceRegression
end M311
