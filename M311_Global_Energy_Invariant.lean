import M311_Polynomial_Potential_Bound

/-!
# Global energy monotonicity invariant for the exact M-311 potential

This closes a genuine invariant gap in the current controller: because the
Boolean-energy coefficient exceeds the entire possible SEB/diversity
contribution, a non-increasing Information-Lagrangian cannot increase
population Boolean violation energy.

This theorem is deliberately scoped to the implemented potential. It does
not assert that energy strictly decreases, that a fixed point is satisfying,
or that every satisfiable instance is reachable.
-/

namespace M311
namespace CoupledPopulation

open M311.Complexity.SAT

variable {n K : ℕ}

/-- The part of the Information-Lagrangian not multiplied by Boolean energy. -/
def secondaryPotential (X : Population n K) : ℕ :=
  sebCorrelation X +
    (K * K * n - min (informationDiversity X) (K * K * n))

/-- Uniform bound on the complete secondary contribution. -/
theorem secondaryPotential_le (X : Population n K) :
    secondaryPotential X ≤ K * n * n + K * K * n := by
  unfold secondaryPotential
  have hC := sebCorrelation_le X
  calc
    sebCorrelation X +
        (K * K * n - min (informationDiversity X) (K * K * n))
      ≤ K * n * n + (K * K * n) := by
          exact Nat.add_le_add hC (Nat.sub_le _ _)
    _ = K * n * n + K * K * n := rfl

/-- The Boolean-energy scale strictly exceeds every possible secondary
contribution, including the degenerate zero-population case. -/
theorem secondary_bound_lt_scale :
    K * n * n + K * K * n < lagrangianScale n K := by
  have hK : K ≤ K * K := by
    nlinarith
  have hterm : K * n * n ≤ K * K * n * n := by
    simpa [Nat.mul_assoc] using Nat.mul_le_mul_right (n * n) hK
  unfold lagrangianScale
  calc
    K * n * n + K * K * n ≤ K * K * n * n + K * K * n :=
      Nat.add_le_add_right hterm _
    _ < K * K * n * n + K * K * n + 1 :=
      Nat.lt_succ_self _

/-- Rewriting the concrete potential as primary Boolean energy plus its
bounded secondary contribution. -/
theorem informationLagrangian_eq_primary_add_secondary
    (X : Population n K) (f : CNF n) :
    informationLagrangian X f =
      booleanEnergy X f * lagrangianScale n K +
        secondaryPotential X := by
  simp [informationLagrangian, secondaryPotential, Nat.add_assoc]

/-- **Global M-311 energy invariant.** If an exact population transition
does not increase the implemented Information-Lagrangian, it cannot
increase total Boolean clause-violation energy.

The proof uses the strict scale separation, not a heuristic or a spectral
ranking assumption. -/
theorem booleanEnergy_monotone_of_informationLagrangian_monotone
    (X Y : Population n K) (f : CNF n)
    (hL : informationLagrangian Y f ≤ informationLagrangian X f) :
    booleanEnergy Y f ≤ booleanEnergy X f := by
  by_contra hnot
  have hE : booleanEnergy X f < booleanEnergy Y f :=
    Nat.lt_of_not_ge hnot
  let S := lagrangianScale n K
  let B := K * n * n + K * K * n
  have hscale : B < S := secondary_bound_lt_scale (n := n) (K := K)
  have hmul :
      booleanEnergy X f * S + S ≤ booleanEnergy Y f * S := by
    have hsucc : booleanEnergy X f + 1 ≤ booleanEnergy Y f :=
      Nat.succ_le_of_lt hE
    have h := Nat.mul_le_mul_right S hsucc
    simpa [S, Nat.add_mul] using h
  have hYlower :
      booleanEnergy Y f * S ≤ informationLagrangian Y f := by
    rw [informationLagrangian_eq_primary_add_secondary]
    exact Nat.le_add_right _ _
  have hXupper :
      informationLagrangian X f ≤ booleanEnergy X f * S + B := by
    rw [informationLagrangian_eq_primary_add_secondary]
    exact Nat.add_le_add_left
      (secondaryPotential_le X) _
  have hgap :
      booleanEnergy X f * S + B < booleanEnergy X f * S + S :=
    Nat.add_lt_add_left hscale _
  omega

/-- The concrete exact-spectrum controller preserves the global energy
invariant at every step. -/
theorem exactCoupledStep_booleanEnergy_nonincreasing
    (X : Population n K) (f : CNF n) :
    booleanEnergy (exactCoupledStep X f) f ≤ booleanEnergy X f := by
  apply booleanEnergy_monotone_of_informationLagrangian_monotone
  exact exactCoupledStep_nonincreasing X f

end CoupledPopulation
end M311
