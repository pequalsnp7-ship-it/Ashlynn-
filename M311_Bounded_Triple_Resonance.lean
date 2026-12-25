import M311_Bounded_Pair_Resonance

/-!
# Bounded triple-resonance extension

The bounded pair family has positive-energy stationary states even on the
existing satisfiable seven-clause regression formula. This module adds
simultaneous three-coordinate perturbations as the next bounded resonance
order. It proves the candidate-domain bound and the exact regression escape.
It does NOT claim that triples suffice for arbitrary 3-SAT.
-/

namespace M311
namespace CoupledPopulation

variable {n K : ℕ}

/-- All ordered member/coordinate triple slots before canonical filtering. -/
def allTripleSlots : List (Fin K × Fin n × Fin n × Fin n) :=
  (List.finRange K).flatMap fun r =>
    (List.finRange n).flatMap fun i =>
      (List.finRange n).flatMap fun j =>
        (List.finRange n).map fun k => (r, i, j, k)

/-- Canonical triples: one population member and three increasing coordinates. -/
def candidateTripleMoves : List (Fin K × Fin n × Fin n × Fin n) :=
  (allTripleSlots (n := n) (K := K)).filter fun q =>
    decide (q.2.1.val < q.2.2.1.val ∧
      q.2.2.1.val < q.2.2.2.val)

/-- The raw triple-slot domain has exactly K*n^3 entries. -/
theorem allTripleSlots_length :
    (allTripleSlots (n := n) (K := K)).length = K * n * n * n := by
  simp [allTripleSlots, Nat.mul_assoc]

/-- Canonical triple filtering cannot increase the K*n^3 candidate count. -/
theorem candidateTripleMoves_length_le :
    (candidateTripleMoves (n := n) (K := K)).length ≤ K * n * n * n := by
  unfold candidateTripleMoves
  exact Nat.le_trans (List.length_filter_le _ _)
    (by simp [allTripleSlots, Nat.mul_assoc])

/-- Simultaneously flip three distinct coordinates of one population member. -/
def flipTripleMember (X : Population n K) (r : Fin K)
    (i j k : Fin n) : Population n K :=
  fun s l =>
    if s = r ∧ (l = i ∨ l = j ∨ l = k) then !(X s l) else X s l

/-- Exact strict-Information-Lagrangian filter over the bounded triple family. -/
def admissibleTripleMoves (X : Population n K)
    (f : M311.Complexity.SAT.CNF n) :
    List (Fin K × Fin n × Fin n × Fin n) :=
  (candidateTripleMoves (n := n) (K := K)).filter fun q =>
    decide
      (informationLagrangian
          (flipTripleMember X q.1 q.2.1 q.2.2.1 q.2.2.2) f <
        informationLagrangian X f)

/-- Admissible triple moves are bounded by the explicit K*n^3 domain. -/
theorem admissibleTripleMoves_length_le (X : Population n K)
    (f : M311.Complexity.SAT.CNF n) :
    (admissibleTripleMoves X f).length ≤ K * n * n * n := by
  unfold admissibleTripleMoves
  exact Nat.le_trans (List.length_filter_le _ _)
    candidateTripleMoves_length_le



/-- Deterministic triple-resonance transition: select the first admissible
three-coordinate move, or hold at the current state. -/
def tripleCoupledStep (X : Population n K)
    (f : M311.Complexity.SAT.CNF n) : Population n K :=
  match admissibleTripleMoves X f with
  | [] => X
  | (r, i, j, k) :: _ => flipTripleMember X r i j k

/-- Every selected triple-resonance transition strictly decreases the exact
integer Information-Lagrangian. -/
theorem tripleCoupledStep_decreases (X : Population n K)
    (f : M311.Complexity.SAT.CNF n)
    (h : admissibleTripleMoves X f ≠ []) :
    informationLagrangian (tripleCoupledStep X f) f <
      informationLagrangian X f := by
  unfold tripleCoupledStep at *
  cases hm : admissibleTripleMoves X f with
  | nil => exact False.elim (h hm)
  | cons q qs =>
      rcases q with ⟨r, i, j, k⟩
      have hmem : (r, i, j, k) ∈ admissibleTripleMoves X f := by
        simp [hm]
      have hlt :
          informationLagrangian (flipTripleMember X r i j k) f <
            informationLagrangian X f :=
        of_decide_eq_true (List.mem_filter.mp hmem).2
      exact hlt

/-- Triple-resonance never increases the exact integer potential. -/
theorem tripleCoupledStep_nonincreasing (X : Population n K)
    (f : M311.Complexity.SAT.CNF n) :
    informationLagrangian (tripleCoupledStep X f) f ≤
      informationLagrangian X f := by
  cases hm : admissibleTripleMoves X f with
  | nil => simp [tripleCoupledStep, hm]
  | cons q qs =>
      have hne : admissibleTripleMoves X f ≠ [] := by simp [hm]
      have hlt := tripleCoupledStep_decreases X f hne
      exact Nat.le_of_lt (by simpa [tripleCoupledStep, hm] using hlt)

/-- If the triple controller changes the population, it selected an
admissible triple and therefore strictly decreases the potential. -/
theorem tripleCoupledStep_drop_of_ne (X : Population n K)
    (f : M311.Complexity.SAT.CNF n)
    (hne : tripleCoupledStep X f ≠ X) :
    informationLagrangian (tripleCoupledStep X f) f <
      informationLagrangian X f := by
  by_cases hnil : admissibleTripleMoves X f = []
  · exact False.elim (hne (by simp [tripleCoupledStep, hnil]))
  · exact tripleCoupledStep_decreases X f (by simpa using hnil)

/-- Orbit of the deterministic bounded triple-resonance controller. -/
def tripleCoupledOrbit (X : Population n K)
    (f : M311.Complexity.SAT.CNF n) : ℕ → Population n K :=
  M311.Complexity.SAT.PotentialBound.orbit
    (fun Y => tripleCoupledStep Y f) X

/-- The triple controller reaches a fixed point within at most its initial
integer Information-Lagrangian value. This is a fixed-point theorem only;
it does not assert that the fixed point satisfies the CNF. -/
theorem tripleCoupledStep_reaches_fixed_point_bounded
    (X : Population n K) (f : M311.Complexity.SAT.CNF n) :
    ∃ t, t ≤ informationLagrangian X f ∧
      tripleCoupledStep (tripleCoupledOrbit X f t) f =
        tripleCoupledOrbit X f t := by
  obtain ⟨t, ht, hfixed⟩ :=
    M311.Complexity.SAT.PotentialBound.reaches_fixed_point_bounded
      (step := fun Y => tripleCoupledStep Y f)
      (potential := fun Y => informationLagrangian Y f)
      X
      (by
        intro Y hne
        exact tripleCoupledStep_drop_of_ne Y f hne)
  refine ⟨t, ht, ?_⟩
  simpa [tripleCoupledOrbit, M311.Complexity.SAT.PotentialBound.orbit] using hfixed

end CoupledPopulation

namespace Complexity.SAT.TripleResonanceRegression

open M311.CoupledPopulation
open M311.Complexity.SAT.GlobalReachabilityAudit

/-- A second positive-energy state of the same satisfiable formula. -/
def pairStationaryAssignment : Assignment 3 :=
  fun i => if i.val = 2 then true else false

def pairStationaryPopulation : Population 3 1 :=
  fun _ => pairStationaryAssignment

/-- No simultaneous two-coordinate flip strictly lowers the exact
Information-Lagrangian at this positive-energy state. -/
theorem no_pair_descent_at_regression_state :
    ∀ r : Fin 1, ∀ i j : Fin 3,
      ¬ (informationLagrangian
          (flipPairMember pairStationaryPopulation r i j) witnessFormula <
        informationLagrangian pairStationaryPopulation witnessFormula) := by
  intro r i j
  fin_cases r
  fin_cases i <;> fin_cases j <;> decide

/-- The pair controller is genuinely stationary here, with positive
Boolean energy, despite the input formula being satisfiable. -/
theorem pair_stationary_positive_energy :
    pairStationary pairStationaryPopulation witnessFormula ∧
      booleanEnergy pairStationaryPopulation witnessFormula = 1 := by
  constructor
  · unfold pairStationary admissiblePairMoves
    apply List.filter_eq_nil_iff.mpr
    intro q hq hdec
    rcases q with ⟨r, i, j⟩
    exact (no_pair_descent_at_regression_state r i j)
      (of_decide_eq_true hdec)
  · decide

/-- Flipping all three coordinates reaches the certified satisfying
assignment from the pair-stationary positive-energy state. -/
def tripleEscapeState : Population 3 1 :=
  flipTripleMember pairStationaryPopulation
    (⟨0, by decide⟩ : Fin 1)
    (⟨0, by decide⟩ : Fin 3)
    (⟨1, by decide⟩ : Fin 3)
    (⟨2, by decide⟩ : Fin 3)

theorem triple_escape_reaches_satisfying_assignment :
    tripleEscapeState (⟨0, by decide⟩ : Fin 1) =
      satisfyingAssignment := by
  funext i
  fin_cases i <;> decide

/-- The three-coordinate resonance escape has zero Boolean energy. -/
theorem triple_escape_zero_energy :
    booleanEnergy tripleEscapeState witnessFormula = 0 := by
  decide

/-- The same triple escape strictly lowers the implemented integer
Information-Lagrangian, not only Boolean energy. -/
theorem triple_escape_strictly_lowers_lagrangian :
    informationLagrangian tripleEscapeState witnessFormula <
      informationLagrangian pairStationaryPopulation witnessFormula := by
  decide

/-- The regression escape is a member of the canonical bounded triple family. -/
theorem triple_escape_is_candidate :
    ((⟨0, by decide⟩ : Fin 1),
      (⟨0, by decide⟩ : Fin 3),
      (⟨1, by decide⟩ : Fin 3),
      (⟨2, by decide⟩ : Fin 3)) ∈
        candidateTripleMoves (n := 3) (K := 1) := by
  apply List.mem_filter.mpr
  constructor
  · simp [candidateTripleMoves, allTripleSlots]
  · decide

/-- The triple escape passes the exact strict-descent admission predicate. -/
theorem triple_escape_is_admissible :
    (admissibleTripleMoves pairStationaryPopulation witnessFormula).length > 0 := by
  have hdec :
      decide
        (informationLagrangian tripleEscapeState witnessFormula <
          informationLagrangian pairStationaryPopulation witnessFormula) = true :=
    decide_eq_true triple_escape_strictly_lowers_lagrangian
  have hmem :
      ((⟨0, by decide⟩ : Fin 1),
        (⟨0, by decide⟩ : Fin 3),
        (⟨1, by decide⟩ : Fin 3),
        (⟨2, by decide⟩ : Fin 3)) ∈
          admissibleTripleMoves pairStationaryPopulation witnessFormula := by
    apply List.mem_filter.mpr
    exact ⟨triple_escape_is_candidate, hdec⟩
  have hne :
      admissibleTripleMoves pairStationaryPopulation witnessFormula ≠ [] :=
    List.ne_nil_of_mem hmem
  exact List.length_pos_iff.mpr hne

end TripleResonanceRegression
end SAT
end Complexity
end M311
