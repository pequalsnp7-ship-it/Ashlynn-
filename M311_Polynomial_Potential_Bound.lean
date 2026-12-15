import M311_Coupled_Population_Dynamics

/-!
# Polynomial upper bound for the concrete M-311 information potential

This file derives an explicit polynomial upper bound directly from the
finite-sum definitions in CoupledPopulation. It does NOT infer SAT
reachability from finite descent. The bound applies to the exact potential
already used by the coupled population controller.
-/

namespace M311
namespace CoupledPopulation

variable {n K : ℕ}

/-- A clause filter cannot contain more entries than the original formula. -/
theorem memberViolationEnergy_le (a : Assignment n) (f : CNF n) :
    memberViolationEnergy a f ≤ f.length := by
  unfold memberViolationEnergy
  exact List.length_filter_le _ _

/-- Total population violation energy is at most K times the clause count. -/
theorem booleanEnergy_le (X : Population n K) (f : CNF n) :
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
    _ = K * n * n := by simp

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
    _ = K * K * n := by simp

/-- Explicit polynomial upper bound for the implemented integer
Information-Lagrangian. This is derived from the actual definitions:
E ≤ K*m, C ≤ K*n², and the diversity deficit ≤ K²*n. -/
theorem informationLagrangian_polynomial_bound
    (X : Population n K) (f : CNF n) :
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

end CoupledPopulation
end M311
