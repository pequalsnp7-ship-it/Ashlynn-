import M311_Coupled_Population_Dynamics

/-!
# Integrated M-311 polynomial potential accounting

This module closes the accounting gap for the *actual integrated controller*,
including its coordinated-pair fallback. It proves a polynomial bound on
strictly accepted transitions. It does not turn a fixed point into SAT/UNSAT,
and does not claim a polynomial total decision procedure.
-/

namespace M311
namespace CoupledPopulation

open M311.Complexity.SAT

variable {n K : ℕ}

/-- Each member's violated-clause count is bounded by the input clause count. -/
theorem integrated_memberViolationEnergy_le
    (a : Assignment n) (f : CNF n) :
    memberViolationEnergy a f ≤ f.length := by
  unfold memberViolationEnergy
  exact List.length_filter_le _ _

/-- The total population Boolean energy is at most K times the clause count. -/
theorem integrated_booleanEnergy_le
    (X : Population n K) (f : CNF n) :
    booleanEnergy X f ≤ K * f.length := by
  unfold booleanEnergy
  calc
    (∑ r : Fin K, memberViolationEnergy (X r) f)
        ≤ ∑ _r : Fin K, f.length := by
          apply Finset.sum_le_sum
          intro r hr
          exact integrated_memberViolationEnergy_le (X r) f
    _ = K * f.length := by simp

/-- The SEB correlation sum is bounded by K*n*n summands. -/
theorem integrated_sebCorrelation_le (X : Population n K) :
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

/-- Information diversity is bounded by K*K*n unit summands. -/
theorem integrated_informationDiversity_le (X : Population n K) :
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

/-- Explicit polynomial upper bound for the exact integer potential used by
the integrated M-311 population transition. -/
theorem integrated_informationLagrangian_polynomial_bound
    (X : Population n K) (f : CNF n) :
    informationLagrangian X f ≤
      K * f.length * (K * K * n * n + K * K * n + 1) +
        K * n * n + K * K * n := by
  unfold informationLagrangian
  have hE := integrated_booleanEnergy_le X f
  have hC := integrated_sebCorrelation_le X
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

/-- The coordinated resonance fallback also never raises the exact potential:
it either holds or accepts only a strict decrease. -/
theorem exactCoordinatedPairStep_nonincreasing
    (X : Population n K) (f : CNF n) :
    informationLagrangian (exactCoordinatedPairStep X f) f ≤
      informationLagrangian X f := by
  unfold exactCoordinatedPairStep
  cases h : exactAdmissiblePairMoves X f with
  | nil =>
      simp [h]
  | cons q qs =>
      have hmem : q ∈ exactAdmissiblePairMoves X f := by simp [h]
      have hlt :
          informationLagrangian (flipPairMember X q.1 q.2.1 q.2.2) f <
            informationLagrangian X f :=
        of_decide_eq_true (List.mem_filter.mp hmem).2
      exact Nat.le_of_lt hlt

/-- The complete integrated controller is non-increasing, including the
coordinated two-coordinate resonance fallback. -/
theorem exactCoupledStep_nonincreasing_integrated
    (X : Population n K) (f : CNF n) :
    informationLagrangian (exactCoupledStep X f) f ≤
      informationLagrangian X f := by
  unfold exactCoupledStep
  cases h : exactAdmissibleMoves X f with
  | nil =>
      exact exactCoordinatedPairStep_nonincreasing X f
  | cons q qs =>
      have hmem : q ∈ exactAdmissibleMoves X f := by simp [h]
      have hlt :
          informationLagrangian (flipMember X q.1 q.2) f <
            informationLagrangian X f :=
        of_decide_eq_true (List.mem_filter.mp hmem).2
      exact Nat.le_of_lt hlt

/-- Count strictly accepted decreases in a trajectory. -/
def integratedAcceptedTransitionCount
    (Y : ℕ → Population n K) (f : CNF n) : ℕ → ℕ
  | 0 => 0
  | t + 1 =>
      integratedAcceptedTransitionCount Y f t +
        if informationLagrangian (Y (t + 1)) f <
            informationLagrangian (Y t) f then 1 else 0

/-- For any non-increasing trajectory, accepted strict decreases are
bounded by the initial natural-valued potential. -/
theorem integrated_accepted_transition_count_le
    (Y : ℕ → Population n K) (f : CNF n) (T : ℕ)
    (hmono : ∀ t, t < T →
      informationLagrangian (Y (t + 1)) f ≤
        informationLagrangian (Y t) f) :
    integratedAcceptedTransitionCount Y f T ≤
      informationLagrangian (Y 0) f := by
  have hmain : ∀ t, t ≤ T →
      integratedAcceptedTransitionCount Y f t +
        informationLagrangian (Y t) f ≤
          informationLagrangian (Y 0) f := by
    intro t
    induction t with
    | zero =>
        intro ht
        simp [integratedAcceptedTransitionCount]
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
        simp only [integratedAcceptedTransitionCount]
        omega
  have hbound := hmain T le_rfl
  omega

/-- The integrated M-311 controller's number of accepted strict transitions
is bounded by an explicit polynomial in n, clause count, and K. This is a
bound on accepted moves, not on SAT/UNSAT decision or witness reachability. -/
theorem exact_integrated_controller_accepted_moves_polynomial_bound
    (X : Population n K) (f : CNF n) (T : ℕ) :
    integratedAcceptedTransitionCount
      (fun t => exactCoupledOrbit X f t) f T ≤
      K * f.length * (K * K * n * n + K * K * n + 1) +
        K * n * n + K * K * n := by
  apply Nat.le_trans
    (integrated_accepted_transition_count_le
      (fun t => exactCoupledOrbit X f t) f T ?_)
    (integrated_informationLagrangian_polynomial_bound X f)
  intro t ht
  exact exactCoupledStep_nonincreasing_integrated
    (exactCoupledOrbit X f t) f

end CoupledPopulation
end M311
