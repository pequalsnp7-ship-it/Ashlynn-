import M311_Coupled_Population_Dynamics

/-!
# Coordinated resonance escape: a bounded, independently checked extension

This module preserves the known positive-energy SAT counterexample to the
single-coordinate controller and proves that one coordinated two-coordinate
transition escapes that exact trap. It is an instance theorem, not a universal
reachability theorem. The pair transition is kept separate from the existing
single-coordinate controller so its semantics remain auditable.
-/

namespace M311
namespace Complexity
namespace SAT
namespace CoordinatedResonance

open M311.CoupledPopulation

private def x : Fin 3 := ⟨0, by decide⟩
private def y : Fin 3 := ⟨1, by decide⟩
private def z : Fin 3 := ⟨2, by decide⟩

private def pos (i : Fin 3) : Literal 3 := ⟨i, true⟩
private def neg (i : Fin 3) : Literal 3 := ⟨i, false⟩

/-- The seven-clause satisfiable instance exposing the local trap. -/
def witnessFormula : CNF 3 :=
  [ [neg y, pos x, pos x]
  , [pos x, pos z, neg z]
  , [pos z, neg z, neg z]
  , [pos y, neg x, neg x]
  , [pos y, neg y, pos z]
  , [neg z, neg x, neg z]
  , [pos x, pos y, pos x] ]

/-- Positive-energy local state: x=false, y=true, z=true. -/
def stationaryAssignment : Assignment 3 :=
  fun i => if i = x then false else true

/-- The coordinated target: x=true, y=true, z=false. -/
def satisfyingAssignment : Assignment 3 :=
  fun i => if i = x then true else if i = y then true else false

def stationaryPopulation : Population 3 1 :=
  fun _ => stationaryAssignment

theorem witnessFormula_is_sat : IsSAT witnessFormula := by
  refine ⟨satisfyingAssignment, ?_⟩
  decide

theorem stationaryAssignment_positive_energy :
    memberViolationEnergy stationaryAssignment witnessFormula = 1 := by
  decide

/-- A simultaneous two-coordinate transition in one population member. -/
def flipPairMember {n K : ℕ} (X : Population n K)
    (r : Fin K) (i j : Fin n) : Population n K :=
  fun s k =>
    if s = r ∧ (k = i ∨ k = j) then !(X s k) else X s k

/-- Canonical finite set of distinct-coordinate pair perturbations. -/
def pairCandidateMoves {n K : ℕ} :
    List (Fin K × (Fin n × Fin n)) :=
  ((List.finRange K).flatMap fun r =>
    (List.finRange n).flatMap fun i =>
      (List.finRange n).map fun j => (r, (i, j))).filter
        (fun q => decide (q.2.1 ≠ q.2.2))

/-- Pair resonance score: product of the two current exact spectral
participation values. -/
def pairResonanceScore {n K : ℕ} (X : Population n K)
    (q : Fin K × (Fin n × Fin n)) : ℕ :=
  exactSpectralScore X (q.1, q.2.1) *
    exactSpectralScore X (q.1, q.2.2)

/-- Pair perturbations ranked by spectral resonance, with stable canonical
ordering for equal scores. -/
def rankedPairMoves {n K : ℕ} (X : Population n K) :
    List (Fin K × (Fin n × Fin n)) :=
  (pairCandidateMoves (n := n) (K := K)).mergeSort
    (fun a b => pairResonanceScore X a > pairResonanceScore X b)

/-- Retain only coordinated pair transitions that strictly decrease the
exact integer Information-Lagrangian. -/
def admissiblePairMoves {n K : ℕ} (X : Population n K) (f : CNF n) :
    List (Fin K × (Fin n × Fin n)) :=
  (rankedPairMoves X).filter fun q =>
    decide (informationLagrangian
      (flipPairMember X q.1 q.2.1 q.2.2) f <
      informationLagrangian X f)

/-- Deterministic coordinated-resonance transition: take the first
spectrally ranked admissible pair, or hold at a pair-stationary state. -/
def coordinatedPairStep {n K : ℕ} (X : Population n K) (f : CNF n) :
    Population n K :=
  match admissiblePairMoves X f with
  | [] => X
  | q :: _ => flipPairMember X q.1 q.2.1 q.2.2

theorem coordinatedPairStep_decreases {n K : ℕ}
    (X : Population n K) (f : CNF n)
    (h : admissiblePairMoves X f ≠ []) :
    informationLagrangian (coordinatedPairStep X f) f <
      informationLagrangian X f := by
  unfold coordinatedPairStep at *
  cases hm : admissiblePairMoves X f with
  | nil => exact False.elim (h hm)
  | cons q qs =>
      have hmem : q ∈ admissiblePairMoves X f := by simp [hm]
      exact of_decide_eq_true (List.mem_filter.mp hmem).2

/-- The generic ranked controller is not claimed to escape this fixture:
its selection behavior requires a separate ranking-reduction proof. The
verified instance-specific x/z coordinated transition is established below. --/

theorem no_lagrangian_decreasing_single_flip :
    ∀ q : Fin 1 × Fin 3,
      ¬ (informationLagrangian
            (flipMember stationaryPopulation q.1 q.2) witnessFormula <
          informationLagrangian stationaryPopulation witnessFormula) := by
  rintro ⟨r, i⟩
  fin_cases r
  fin_cases i <;> decide

theorem exact_controller_is_stationary :
    exactAdmissibleMoves stationaryPopulation witnessFormula = [] := by
  classical
  apply List.eq_nil_iff_forall_not_mem.mpr
  intro q hq
  have hmove := List.mem_filter.mp hq
  have hdecrease :
      informationLagrangian
          (flipMember stationaryPopulation q.1 q.2) witnessFormula <
        informationLagrangian stationaryPopulation witnessFormula :=
    of_decide_eq_true hmove.2
  exact (no_lagrangian_decreasing_single_flip q) hdecrease

/-- The integrated exact controller invokes the coordinated-pair
layer whenever its single-coordinate layer is stationary. This theorem
identifies the actual controller branch without assuming that the spectral
ranking selects a particular pair. -/
theorem exact_controller_uses_coordinated_escape :
    exactCoupledStep stationaryPopulation witnessFormula =
      exactCoordinatedPairStep stationaryPopulation witnessFormula := by
  simp [exactCoupledStep, exact_controller_is_stationary]

/-- The x/z coordinated resonance transition resolves both conflicting
clauses at once and reaches zero Boolean energy. -/
theorem coordinated_resonance_escapes_trap :
    booleanEnergy
      (flipPairMember stationaryPopulation ⟨0, by decide⟩ x z)
      witnessFormula = 0 := by
  decide

/-- The same coordinated transition strictly lowers the exact integer
Information-Lagrangian, not merely the Boolean clause count. -/
theorem coordinated_resonance_lagrangian_decreases :
    informationLagrangian
      (flipPairMember stationaryPopulation ⟨0, by decide⟩ x z)
      witnessFormula <
    informationLagrangian stationaryPopulation witnessFormula := by
  decide

/-- The single-coordinate layer is stationary; the actual controller
therefore delegates to coordinated resonance, and any admissible pair
transition is strictly decreasing in the exact Information-Lagrangian. -/
theorem coordinated_escape_contrasts_local_trap :
    exactCoupledStep stationaryPopulation witnessFormula =
      exactCoordinatedPairStep stationaryPopulation witnessFormula ∧
    (exactAdmissiblePairMoves stationaryPopulation witnessFormula ≠ [] →
      informationLagrangian
        (exactCoupledStep stationaryPopulation witnessFormula)
        witnessFormula <
      informationLagrangian stationaryPopulation witnessFormula) := by
  constructor
  · exact exact_controller_uses_coordinated_escape
  · intro hpair
    exact exactCoupledStep_decreases_of_pair
      stationaryPopulation witnessFormula
      exact_controller_is_stationary hpair

#print axioms witnessFormula_is_sat
#print axioms no_lagrangian_decreasing_single_flip
#print axioms coordinated_resonance_escapes_trap
#print axioms coordinated_resonance_lagrangian_decreases
#print axioms exact_controller_uses_coordinated_escape
#print axioms coordinated_escape_contrasts_local_trap

end CoordinatedResonance
end SAT
end Complexity
end M311
