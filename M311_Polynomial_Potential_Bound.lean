import M311_Coupled_Population_Dynamics
import M311_Potential_Bounded_Progress

/-!
# Polynomial upper bound for the concrete M-311 information potential

This file derives an explicit polynomial upper bound directly from the
finite-sum definitions in CoupledPopulation. It does NOT infer SAT
reachability from finite descent. The bound applies to the exact potential
already used by the coupled population controller.
-/

namespace M311
namespace CoupledPopulation

open M311.Complexity.SAT

variable {n K : ℕ}

/-- A clause filter cannot contain more entries than the original formula. -/
theorem memberViolationEnergy_le (a : Assignment n) (f : M311.Complexity.SAT.CNF n) :
    memberViolationEnergy a f ≤ f.length := by
  unfold memberViolationEnergy
  exact List.length_filter_le _ _

/-- Total population violation energy is at most K times the clause count. -/
theorem booleanEnergy_le (X : Population n K) (f : M311.Complexity.SAT.CNF n) :
    booleanEnergy X f ≤ K * f.length := by
  unfold booleanEnergy
  calc
    (∑ r : Fin K, memberViolationEnergy (X r) f)
        ≤ ∑ _r : Fin K, f.length := by
          apply Finset.sum_le_sum
          intro r hr
          exact memberViolationEnergy_le (X r) f
    _ = K * f.length := by simp

/-- SEB pair-correlation is bounded by the number of ordered coordinate
pairs over all population members. -/
theorem sebCorrelation_le (X : Population n K) :
    sebCorrelation X ≤ K * n * n := by
  unfold sebCorrelation
  calc
    (∑ r : Fin K, ∑ i : Fin n, ∑ j : Fin n,
        if X r i = X r j then 1 else 0)
        ≤ ∑ _r : Fin K, ∑ _i : Fin n, ∑ _j : Fin n, (1 : ℕ) := by
          apply Finset.sum_le_sum
          intro r hr
          apply Finset.sum_le_sum
          intro i hi
          apply Finset.sum_le_sum
          intro j hj
          split <;> omega
    _ = K * n * n := by simp [Nat.mul_assoc]

/-- Information diversity is bounded by all ordered population-coordinate
triples; every summand is either zero or one. -/
theorem informationDiversity_le (X : Population n K) :
    informationDiversity X ≤ K * K * n := by
  unfold informationDiversity
  calc
    (∑ r : Fin K, ∑ s : Fin K, ∑ i : Fin n,
        if X r i = X s i then 0 else 1)
        ≤ ∑ _r : Fin K, ∑ _s : Fin K, ∑ _i : Fin n, (1 : ℕ) := by
          apply Finset.sum_le_sum
          intro r hr
          apply Finset.sum_le_sum
          intro s hs
          apply Finset.sum_le_sum
          intro i hi
          split <;> omega
    _ = K * K * n := by simp [Nat.mul_assoc]

/-- Explicit polynomial upper bound for the implemented integer
Information-Lagrangian. This is derived from the actual definitions:
E ≤ K*m, C ≤ K*n², and the diversity deficit ≤ K²*n. -/
theorem informationLagrangian_polynomial_bound
    (X : Population n K) (f : M311.Complexity.SAT.CNF n) :
    informationLagrangian X f ≤
      K * f.length * (K * K * n * n + K * K * n + 1) +
        K * n * n + K * K * n := by
  unfold informationLagrangian
  have hE := booleanEnergy_le X f
  have hC := sebCorrelation_le X
  calc
    booleanEnergy X f * lagrangianScale n K + sebCorrelation X +
        (K * K * n - min (informationDiversity X) (K * K * n))
        ≤ K * f.length * lagrangianScale n K +
            K * n * n + K * K * n := by
              apply add_le_add
              · apply add_le_add
                · exact Nat.mul_le_mul_right (lagrangianScale n K) hE
                · exact hC
              · exact Nat.sub_le _ _
    _ = K * f.length * (K * K * n * n + K * K * n + 1) +
          K * n * n + K * K * n := by
            simp [lagrangianScale]


/-- A trajectory that makes a strict potential decrease at every step for
the first T transitions has length at most its initial potential. -/
theorem strict_descent_steps_le
    (Y : ℕ → Population n K) (T : ℕ)
    (hdec : ∀ t, t < T →
      informationLagrangian (Y (t + 1)) f <
        informationLagrangian (Y t) f) :
    T ≤ informationLagrangian (Y 0) f := by
  have hmain : ∀ t, t ≤ T →
      informationLagrangian (Y t) f + t ≤
        informationLagrangian (Y 0) f := by
    intro t
    induction t with
    | zero =>
        intro ht
        simp
    | succ t ih =>
        intro ht
        have hprev : t ≤ T := by omega
        have hIH := ih hprev
        have hstep := hdec t (by omega)
        have hNat : informationLagrangian (Y (t + 1)) f + 1 ≤
            informationLagrangian (Y t) f :=
          Nat.succ_le_of_lt hstep
        omega
  have hbound := hmain T le_rfl
  omega


/-- Count strict potential decreases in a trajectory, allowing stationary
steps that leave the potential unchanged. -/
def acceptedTransitionCount (Y : ℕ → Population n K) (f : M311.Complexity.SAT.CNF n) : ℕ → ℕ
  | 0 => 0
  | t + 1 =>
      acceptedTransitionCount Y f t +
        if informationLagrangian (Y (t + 1)) f <
            informationLagrangian (Y t) f then 1 else 0

/-- In any non-increasing trajectory, the number of strict accepted moves
is bounded by the initial natural-valued potential, even if the trajectory
contains arbitrarily many stationary repetitions. -/
theorem accepted_transition_count_le
    (Y : ℕ → Population n K) (T : ℕ)
    (hmono : ∀ t, t < T →
      informationLagrangian (Y (t + 1)) f ≤
        informationLagrangian (Y t) f) :
    acceptedTransitionCount Y f T ≤ informationLagrangian (Y 0) f := by
  have hmain : ∀ t, t ≤ T →
      acceptedTransitionCount Y f t +
        informationLagrangian (Y t) f ≤
          informationLagrangian (Y 0) f := by
    intro t
    induction t with
    | zero =>
        intro ht
        simp [acceptedTransitionCount]
    | succ t ih =>
        intro ht
        have hIH := ih (by omega)
        have hstep := hmono t (by omega)
        have hcost :
            (if informationLagrangian (Y (t + 1)) f <
                informationLagrangian (Y t) f then 1 else 0) +
              informationLagrangian (Y (t + 1)) f ≤
                informationLagrangian (Y t) f := by
          by_cases hlt :
              informationLagrangian (Y (t + 1)) f <
                informationLagrangian (Y t) f
          · simp [hlt]
            omega
          · simp [hlt]
            omega
        simp only [acceptedTransitionCount]
        omega
  have hbound := hmain T le_rfl
  omega

/-- Combined polynomial bound: if the implemented potential never rises,
the total number of accepted M-311 transitions is at most this explicit
polynomial in variable count, clause count, and population size. -/
theorem accepted_transition_count_polynomial_bound
    (Y : ℕ → Population n K) (T : ℕ)
    (hmono : ∀ t, t < T →
      informationLagrangian (Y (t + 1)) f ≤
        informationLagrangian (Y t) f) :
    acceptedTransitionCount Y f T ≤
      K * f.length * (K * K * n * n + K * K * n + 1) +
        K * n * n + K * K * n := by
  exact Nat.le_trans
    (accepted_transition_count_le (f := f) Y T hmono)
    (informationLagrangian_polynomial_bound (Y 0) f)


/-- The actual exact-spectrum M-311 controller never increases the
Information-Lagrangian: it either holds at a stationary state or takes an
admissible strict-decrease move. -/
theorem exactCoupledStep_nonincreasing
    (X : Population n K) (f : M311.Complexity.SAT.CNF n) :
    informationLagrangian (exactCoupledStep X f) f ≤
      informationLagrangian X f := by
  by_cases hsingle : exactAdmissibleMoves X f = []
  · by_cases hpair : exactAdmissiblePairMoves X f = []
    · simp [exactCoupledStep, hsingle, exactCoordinatedPairStep, hpair]
    · rw [exactCoupledStep, hsingle]
      exact Nat.le_of_lt (exactCoordinatedPairStep_decreases X f hpair)
  · have hsingle' : exactAdmissibleMoves X f ≠ [] := by
      intro hnil
      exact hsingle hnil
    exact Nat.le_of_lt (exactCoupledStep_decreases X f hsingle')

/-- Deterministic orbit of the exact-spectrum coupled M-311 controller. -/
def exactCoupledOrbit (X : Population n K) (f : M311.Complexity.SAT.CNF n) :
    ℕ → Population n K
  | 0 => X
  | t + 1 => exactCoupledStep (exactCoupledOrbit X f t) f

/-- Concrete controller theorem: over any finite run, the number of
strictly accepted transitions is bounded by the explicit polynomial
Information-Lagrangian bound. Stationary holds are allowed and do not
inflate the accepted-transition count. -/
theorem exact_controller_accepted_moves_polynomial_bound
    (X : Population n K) (f : M311.Complexity.SAT.CNF n) (T : ℕ) :
    acceptedTransitionCount (exactCoupledOrbit X f) f T ≤
      K * f.length * (K * K * n * n + K * K * n + 1) +
        K * n * n + K * K * n := by
  apply accepted_transition_count_polynomial_bound
  intro t ht
  exact exactCoupledStep_nonincreasing (exactCoupledOrbit X f t) f


/-- Polynomial fixed-point bound for the concrete controller. This combines
the existing fixed-point theorem with the derived polynomial potential bound.
It is deliberately a fixed-point theorem, not a SAT-witness theorem. -/
theorem exact_controller_fixed_point_polynomial_bound
    (X : Population n K) (f : M311.Complexity.SAT.CNF n) :
    ∃ t, t ≤
      K * f.length * (K * K * n * n + K * K * n + 1) +
        K * n * n + K * K * n ∧
      exactCoupledStep
          (M311.Complexity.SAT.PotentialBound.orbit
            (fun Y => exactCoupledStep Y f) X t) f =
        M311.Complexity.SAT.PotentialBound.orbit
          (fun Y => exactCoupledStep Y f) X t := by
  obtain ⟨t, ht, hfixed⟩ :=
    M311.Complexity.SAT.PotentialBound.exact_controller_reaches_fixed_point_bounded
      X f
  refine ⟨t, ?_, hfixed⟩
  exact Nat.le_trans ht (informationLagrangian_polynomial_bound X f)

end CoupledPopulation
end M311
