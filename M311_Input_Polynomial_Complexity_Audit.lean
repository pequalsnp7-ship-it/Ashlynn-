import M311_Polynomial_Potential_Bound
import M311_Input_Derived_Population_Capacity
import M311_Bounded_Pair_Resonance
import M311_Bounded_Triple_Resonance

set_option maxHeartbeats 0

/-!
# M-311: input-polynomial rank and explicit complexity boundary

This module specializes the exact integer Information-Lagrangian bound to
an input-derived population. The formula's clause count is an explicit
hypothesis, never silently identified with an unrelated parameter.

The accepted-move count is bounded on non-increasing trajectories. For the
concrete exact controller, every non-fixed state makes a strict move, so the
fixed-point theorem also bounds total iterations. Neither result proves that
a fixed point is SAT/UNSAT, nor establishes bit-operation complexity.
-/

namespace M311
namespace Complexity
namespace InputPolynomialAudit

open M311.CoupledPopulation

def inputPopulationSize (n m : ℕ) : ℕ := n + m + 1

def inputRankBound (n m : ℕ) : ℕ :=
  let K := inputPopulationSize n m
  K * m * (K * K * n * n + K * K * n + 1) +
    K * n * n + K * K * n

/-- Clause count is tied explicitly to the declared input parameter m. -/
theorem informationLagrangian_input_polynomial_bound
    (n m : ℕ) (X : Population n (inputPopulationSize n m))
    (f : M311.Complexity.SAT.CNF n) (hClauseCount : f.length = m) :
    informationLagrangian X f ≤ inputRankBound n m := by
  simpa [inputRankBound, inputPopulationSize, lagrangianScale, hClauseCount] using
    (M311.CoupledPopulation.informationLagrangian_polynomial_bound
      (n := n) (K := inputPopulationSize n m) X f)

/-- Accepted improvements are polynomially bounded on any non-increasing
trajectory, provided m is the actual number of clauses. -/
theorem accepted_moves_input_polynomial_bound
    (n m : ℕ)
    (Y : ℕ → Population n (inputPopulationSize n m))
    (f : M311.Complexity.SAT.CNF n) (hClauseCount : f.length = m)
    (T : ℕ)
    (hmono : ∀ t, t < T →
      informationLagrangian (Y (t + 1)) f ≤
        informationLagrangian (Y t) f) :
    M311.CoupledPopulation.acceptedTransitionCount Y f T ≤
      inputRankBound n m := by
  apply Nat.le_trans
    (M311.CoupledPopulation.accepted_transition_count_le
      (f := f) Y T hmono)
  exact informationLagrangian_input_polynomial_bound n m (Y 0) f hClauseCount

/-- The concrete exact-spectrum controller inherits the accepted-move
bound. -/
theorem exact_controller_accepted_moves_input_polynomial_bound
    (n m : ℕ)
    (X : Population n (inputPopulationSize n m))
    (f : M311.Complexity.SAT.CNF n) (hClauseCount : f.length = m)
    (T : ℕ) :
    M311.CoupledPopulation.acceptedTransitionCount
      (M311.CoupledPopulation.exactCoupledOrbit X f) f T ≤
        inputRankBound n m := by
  apply accepted_moves_input_polynomial_bound n m
    (M311.CoupledPopulation.exactCoupledOrbit X f) f hClauseCount T
  intro t ht
  exact M311.CoupledPopulation.exactCoupledStep_nonincreasing
    (M311.CoupledPopulation.exactCoupledOrbit X f t) f

/-- Total iterations of the concrete deterministic controller until
its first fixed point are bounded by the input-polynomial rank, when m is
the actual clause count. This uses the genuine one-bit controller theorem:
non-fixed states strictly decrease the natural-valued Information-Lagrangian.
It is a fixed-point bound, not a SAT decision bound. -/
theorem exact_controller_total_steps_to_fixed_point_input_polynomial_bound
    (n m : ℕ)
    (X : Population n (inputPopulationSize n m))
    (f : M311.Complexity.SAT.CNF n) (hClauseCount : f.length = m) :
    ∃ t, t ≤ inputRankBound n m ∧
      M311.CoupledPopulation.exactCoupledStep
          (M311.CoupledPopulation.exactCoupledOrbit X f t) f =
        M311.CoupledPopulation.exactCoupledOrbit X f t := by
  obtain ⟨t, ht, hfixed⟩ :=
    M311.Complexity.SAT.PotentialBound.exact_controller_reaches_fixed_point_bounded
      X f
  refine ⟨t, Nat.le_trans ht ?_, ?_⟩
  · exact informationLagrangian_input_polynomial_bound n m X f hClauseCount
  · have horbit : ∀ k,
        M311.CoupledPopulation.exactCoupledOrbit X f k =
          M311.Complexity.SAT.PotentialBound.orbit
            (fun Y => M311.CoupledPopulation.exactCoupledStep Y f) X k := by
        intro k
        induction k with
        | zero => rfl
        | succ k ih =>
            simp [M311.CoupledPopulation.exactCoupledOrbit,
              M311.Complexity.SAT.PotentialBound.orbit, ih]
    rw [horbit t]
    exact hfixed

def candidateDomainSize (n m : ℕ) : ℕ :=
  inputPopulationSize n m * n

theorem candidate_domain_size_formula (n m : ℕ) :
    candidateDomainSize n m = (n + m + 1) * n := rfl

theorem population_size_le_input_square (n m : ℕ) :
    inputPopulationSize n m ≤ (n + m + 1) * (n + m + 1) := by
  have h : 1 ≤ n + m + 1 := by omega
  unfold inputPopulationSize
  nlinarith

/-- Total literal occurrences in a CNF. This is part of the encoded input
size; it must not be hidden when clause widths are unbounded. -/
def literalOccurrenceCount (f : M311.Complexity.SAT.CNF n) : ℕ :=
  (f.map List.length).sum

/-- For 3-CNF, the number of literal occurrences is at most 3m. -/
theorem literal_occurrences_le_three_mul_clause_count
    (f : M311.Complexity.SAT.CNF n)
    (hWidth : ∀ c, c ∈ f → c.length ≤ 3) :
    literalOccurrenceCount f ≤ 3 * f.length := by
  induction f with
  | nil => simp [literalOccurrenceCount]
  | cons c cs ih =>
      have hc : c.length ≤ 3 := hWidth c (by simp)
      have htail : ∀ d, d ∈ cs → d.length ≤ 3 := by
        intro d hd
        exact hWidth d (by simp [hd])
      have hsum : (List.map List.length cs).sum ≤ 3 * cs.length := by
        simpa [literalOccurrenceCount] using ih htail
      change (List.map List.length (c :: cs)).sum ≤ 3 * (c :: cs).length
      simp only [List.map_cons, List.sum_cons, List.length_cons]
      omega

/-- An explicit polynomial envelope for a straightforward scan-and-rank
implementation, measured in elementary list/Boolean/integer operations.
It is a cost target, not yet a theorem about Lean's List.mergeSort runtime
or a compiled executable's bit operations. -/
def scanRankOperationEnvelope (n m : ℕ) : ℕ :=
  let K := inputPopulationSize n m
  let C := K * n
  C * (K * (4 * m) + K * n * n + K * K * n + K) +
    C * C * K

theorem scan_rank_envelope_is_input_polynomial (n m : ℕ) :
    scanRankOperationEnvelope n m =
      (n + m + 1) * n *
        ((n + m + 1) * (4 * m) +
          (n + m + 1) * n * n +
          (n + m + 1) * (n + m + 1) * n +
          (n + m + 1)) +
      ((n + m + 1) * n) * ((n + m + 1) * n) * (n + m + 1) := rfl

/-- A future bit-cost refinement must relate the actual transition's
concrete bit-operation count to a polynomial bound. -/
structure BitCostRefinement where
  stepBitCost : ℕ → ℕ → ℕ
  polynomialBound : ℕ → ℕ → ℕ
  boundProof : ∀ n m, stepBitCost n m ≤ polynomialBound n m

/-- Separate obligations for a full polynomial-time decision theorem. -/
structure FullPolynomialDecisionObligations where
  escapeOrUnsat : Prop
  totalTransitionBound : Prop
  bitCostRefinement : Prop
  decisionSoundness : Prop
  decisionCompleteness : Prop



/-- Input-polynomial bound for the pair controller's total transitions
until it reaches a state with no admissible two-coordinate resonance move.
Here m is explicitly the actual clause count. This is a bound on arrival
at pair-stationarity, not on reaching a satisfying assignment. -/
theorem pair_controller_total_steps_to_pair_stationarity_input_polynomial_bound
    (n m : ℕ)
    (X : M311.CoupledPopulation.Population n (inputPopulationSize n m))
    (f : M311.Complexity.SAT.CNF n) (hClauseCount : f.length = m) :
    ∃ t, t ≤ inputRankBound n m ∧
      M311.CoupledPopulation.pairStationary
        (M311.CoupledPopulation.pairCoupledOrbit X f t) f := by
  obtain ⟨t, ht, hstationary⟩ :=
    M311.CoupledPopulation.pairCoupledOrbit_reaches_pairStationary X f
  refine ⟨t, Nat.le_trans ht
    (informationLagrangian_input_polynomial_bound n m X f hClauseCount),
    hstationary⟩



/-- Input-polynomial bound for the triple controller's total transitions
until it reaches a state with no admissible three-coordinate resonance move.
The formula size m is explicitly its actual clause count. This is not a
bound for reaching a satisfying assignment. -/
theorem triple_controller_total_steps_to_fixed_point_input_polynomial_bound
    (n m : ℕ)
    (X : M311.CoupledPopulation.Population n (inputPopulationSize n m))
    (f : M311.Complexity.SAT.CNF n) (hClauseCount : f.length = m) :
    ∃ t, t ≤ inputRankBound n m ∧
      M311.CoupledPopulation.tripleCoupledStep
          (M311.CoupledPopulation.tripleCoupledOrbit X f t) f =
        M311.CoupledPopulation.tripleCoupledOrbit X f t := by
  obtain ⟨t, ht, hfixed⟩ :=
    M311.CoupledPopulation.tripleCoupledStep_reaches_fixed_point_bounded X f
  exact ⟨t,
    Nat.le_trans ht
      (informationLagrangian_input_polynomial_bound n m X f hClauseCount),
    hfixed⟩

end InputPolynomialAudit
end Complexity
end M311
