import M311_SAT_Witness_Verifier
import M311_Population_Spectral_SEB

/-!
# M-311 coupled population dynamics

This module gives an explicit finite-state coupled population model.
It formalizes exact Boolean energy, inter-member information diversity,
within-member SEB correlation, a certified integer spectral mode, and a
deterministic lexicographic transition over all one-bit population moves.

The module deliberately does not claim that local descent reaches zero
energy on every satisfiable CNF. The finite descent theorem only bounds
accepted transitions. Global reachability and UNSAT certification remain
separate obligations.
-/

namespace M311
namespace CoupledPopulation

open M311.Complexity.SAT

variable {n K : ℕ}

/-- A population contains K Boolean conformations of the same n-variable
instance. -/
abbrev Population (n K : ℕ) := Fin K → Assignment n

/-- Flip one coordinate of one population member. -/
def flipMember (X : Population n K) (r : Fin K) (i : Fin n) :
    Population n K :=
  fun s j => if s = r ∧ j = i then !(X s j) else X s j

/-- Total number of violated clauses across the population. -/
def memberViolationEnergy (a : Assignment n) (f : CNF n) : ℕ :=
  (f.filter (fun c => !(evalClause a c))).length

def booleanEnergy (X : Population n K) (f : CNF n) : ℕ :=
  ∑ r : Fin K, memberViolationEnergy (X r) f

/-- Inter-member disagreement: a discrete information-diversity measure. -/
def informationDiversity (X : Population n K) : ℕ :=
  ∑ r : Fin K, ∑ s : Fin K, ∑ i : Fin n,
    if X r i = X s i then 0 else 1

/-- SEB correlation counts within-member agreement between coordinate pairs. -/
def sebCorrelation (X : Population n K) : ℕ :=
  ∑ r : Fin K, ∑ i : Fin n, ∑ j : Fin n,
    if X r i = X r j then 1 else 0

/-- A bounded integer information-Lagrangian. The first coefficient is
chosen larger than the maximum possible secondary contribution, so a
one-unit reduction in Boolean energy dominates every diversity/coupling
change. -/
def lagrangianScale (n K : ℕ) : ℕ := K * K * n * n + K * K * n + 1

def informationLagrangian (X : Population n K) (f : CNF n) : ℕ :=
  booleanEnergy X f * lagrangianScale n K +
    sebCorrelation X +
    (K * K * n - min (informationDiversity X) (K * K * n))

/-- Integer population correlation matrix. Entry (i,j) counts members
whose two coordinates agree, minus those for which they disagree. -/
def correlation (X : Population n K) (i j : Fin n) : ℤ :=
  (∑ r : Fin K, if X r i = X r j then (1 : ℤ) else (-1 : ℤ))

/-- Matrix-vector action of the correlation operator. -/
def correlationMulVec (X : Population n K) (v : Fin n → ℤ) (i : Fin n) : ℤ :=
  ∑ j : Fin n, correlation X i j * v j

/-- A certified integer eigenmode of the population correlation operator.
The equation is checkable using exact integer arithmetic. -/
structure SpectralMode (X : Population n K) where
  eigenvalue : ℤ
  vector : Fin n → ℤ
  nonzero : ∃ i, vector i ≠ 0
  eigen_equation : ∀ i,
    correlationMulVec X vector i = eigenvalue * vector i

/-- Participation of an eigenmode: number of coordinates on which it is
nonzero. This exact support statistic is used in the transition score. -/
def spectralParticipation (v : Fin n → ℤ) : ℕ :=
  (Finset.univ.filter fun i => v i ≠ 0).card

/-- Spectral alignment of a proposed flip with a certified mode.
The mode's total support participation scales each coordinate's spectral
weight; zero-weight coordinates are excluded from the transition. -/
def spectralFlipScore (X : Population n K) (mode : SpectralMode X)
    (r : Fin K) (i : Fin n) : ℕ :=
  Int.natAbs (mode.vector i) * spectralParticipation mode.vector

/-- All possible one-bit population perturbations in canonical order. -/
def candidateMoves : List (Fin K × Fin n) :=
  (List.finRange K).flatMap fun r =>
    (List.finRange n).map fun i => (r, i)

/-- A candidate is admissible when it strictly lowers the exact
information-Lagrangian. -/
def admissibleMoves (X : Population n K) (mode : SpectralMode X)
    (f : CNF n) : List (Fin K × Fin n) :=
  (candidateMoves (n := n) (K := K)).filter fun q =>
    decide
      (informationLagrangian (flipMember X q.1 q.2) f <
        informationLagrangian X f ∧
       0 < spectralFlipScore X mode q.1 q.2)

/-- Deterministic lexicographic coupled transition: choose the first
admissible population-coordinate perturbation, or hold at a fixed point. -/
def coupledStep (X : Population n K) (mode : SpectralMode X)
    (f : CNF n) : Population n K :=
  match admissibleMoves X mode f with
  | [] => X
  | (r, i) :: _ => flipMember X r i

/-- A state is stationary when no coupled one-bit perturbation lowers
the Information-Lagrangian. -/
def coupledStationary (X : Population n K) (mode : SpectralMode X)
    (f : CNF n) : Prop :=
  admissibleMoves X mode f = []

/-- The transition either holds or performs a population-coupled flip. -/
theorem coupledStep_cases (X : Population n K) (mode : SpectralMode X)
    (f : CNF n) :
    coupledStep X mode f = X ∨
      ∃ r i, coupledStep X mode f = flipMember X r i := by
  unfold coupledStep
  cases h : admissibleMoves X mode f with
  | nil => exact Or.inl rfl
  | cons q qs =>
      rcases q with ⟨r, i⟩
      exact Or.inr ⟨r, i, rfl⟩

/-- If the state is not stationary, the chosen first transition is
strictly descending in the Information-Lagrangian. -/
theorem coupledStep_decreases (X : Population n K) (mode : SpectralMode X)
    (f : CNF n) (h : admissibleMoves X mode f ≠ []) :
    informationLagrangian (coupledStep X mode f) f <
      informationLagrangian X f := by
  unfold coupledStep at *
  cases hm : admissibleMoves X mode f with
  | nil => exact False.elim (h hm)
  | cons q qs =>
      rcases q with ⟨r, i⟩
      have hmem : (r, i) ∈ admissibleMoves X mode f := by simp [hm]
      have hpair : informationLagrangian (flipMember X r i) f <
          informationLagrangian X f ∧
          0 < spectralFlipScore X mode r i :=
        of_decide_eq_true (List.mem_filter.mp hmem |>.2)
      exact hpair.1

/-- Every accepted transition decreases a natural-valued potential.
Consequently a trajectory cannot make infinitely many accepted transitions.
This is a well-foundedness statement, not a polynomial bound yet. -/
theorem no_infinite_strict_descent (X : Population n K) (f : CNF n)
    (Y : ℕ → Population n K)
    (hdec : ∀ t, informationLagrangian (Y (t + 1)) f <
      informationLagrangian (Y t) f) :
    False := by
  have hmono : ∀ t, informationLagrangian (Y t) f + t ≤
      informationLagrangian (Y 0) f := by
    intro t
    induction t with
    | zero => simp
    | succ t ih =>
        have hs := Nat.succ_le_of_lt (hdec t)
        omega
  have hlarge := hmono (informationLagrangian (Y 0) f + 1)
  omega


/-! ## Fully computed exact population-spectrum transition

Unlike the optional input-correlation eigenmode above, this controller uses
the complete-population coupling spectrum proved in
M311_Population_Spectral_SEB. The consensus and transverse components are
recomputed from the current Boolean population for every ranking pass.
-/

/-- Exact spectral participation used to rank a proposed population flip. -/
def exactSpectralScore (X : Population n K) (q : Fin K × Fin n) : ℕ :=
  PopulationSpectrum.spectralParticipation X q.2

/-- Simultaneously flip two distinct coordinates in one population role. -/
def flipPairMember (X : Population n K) (r : Fin K) (i j : Fin n) :
    Population n K :=
  fun s k => if s = r ∧ (k = i ∨ k = j) then !(X s k) else X s k

/-- Canonically enumerate each unordered pair of distinct coordinates. -/
def pairCandidateMoves : List (Fin K × (Fin n × Fin n)) :=
  ((List.finRange K).flatMap fun r =>
    (List.finRange n).flatMap fun i =>
      (List.finRange n).filterMap fun j =>
        if h : i < j then some (r, (i, j)) else none)

/-- Coordinated resonance score from the live exact spectral participation
of both coordinates in the current Boolean population. -/
def exactPairSpectralScore (X : Population n K)
    (q : Fin K × (Fin n × Fin n)) : ℕ :=
  exactSpectralScore X (q.1, q.2.1) *
    exactSpectralScore X (q.1, q.2.2)

/-- Pair candidates are ordered by current spectral resonance, retaining
canonical candidate order when scores tie. -/
def spectrallyRankedPairMoves (X : Population n K) :
    List (Fin K × (Fin n × Fin n)) :=
  (pairCandidateMoves (n := n) (K := K)).mergeSort fun a b =>
    exactPairSpectralScore X a > exactPairSpectralScore X b

/-- Only coordinated moves that strictly lower the fully recomputed exact
Information-Lagrangian are admissible. -/
def exactAdmissiblePairMoves (X : Population n K) (f : CNF n) :
    List (Fin K × (Fin n × Fin n)) :=
  (spectrallyRankedPairMoves X).filter fun q =>
    decide (informationLagrangian
      (flipPairMember X q.1 q.2.1 q.2.2) f <
      informationLagrangian X f)

/-- Deterministic coordinated fallback after all single-coordinate
resonance moves have been exhausted. -/
def exactCoordinatedPairStep (X : Population n K) (f : CNF n) :
    Population n K :=
  match exactAdmissiblePairMoves X f with
  | [] => X
  | q :: _ => flipPairMember X q.1 q.2.1 q.2.2

theorem exactCoordinatedPairStep_decreases (X : Population n K)
    (f : CNF n) (h : exactAdmissiblePairMoves X f ≠ []) :
    informationLagrangian (exactCoordinatedPairStep X f) f <
      informationLagrangian X f := by
  unfold exactCoordinatedPairStep at *
  cases hm : exactAdmissiblePairMoves X f with
  | nil => exact False.elim (h hm)
  | cons q qs =>
      have hmem : q ∈ exactAdmissiblePairMoves X f := by simp [hm]
      exact of_decide_eq_true (List.mem_filter.mp hmem).2

/-- Candidate population flips ranked by the current state's exact
consensus/transverse spectral participation. -/
def spectrallyRankedMoves (X : Population n K) : List (Fin K × Fin n) :=
  (candidateMoves (n := n) (K := K)).mergeSort fun q₁ q₂ =>
    exactSpectralScore X q₁ ≥ exactSpectralScore X q₂

/-- Only spectrally ranked flips that strictly lower the Lagrangian survive. -/
def exactAdmissibleMoves (X : Population n K) (f : CNF n) :
    List (Fin K × Fin n) :=
  (spectrallyRankedMoves X).filter fun q =>
    decide (informationLagrangian (flipMember X q.1 q.2) f <
      informationLagrangian X f)

/-- Exact-spectrum M-311 transition. Spectral participation is refreshed
from the live population on every call. If no single-coordinate resonance
move strictly lowers the exact Information-Lagrangian, the controller
activates the bounded coordinated-pair resonance layer. It holds only when
both admissible move sets are empty. -/
def exactCoupledStep (X : Population n K) (f : CNF n) : Population n K :=
  match exactAdmissibleMoves X f with
  | (r, i) :: _ => flipMember X r i
  | [] => exactCoordinatedPairStep X f

/-- If the single-coordinate layer is stationary but a coordinated pair is
admissible, the engine's actual transition takes the pair step. -/
theorem exactCoupledStep_uses_coordinated_fallback (X : Population n K)
    (f : CNF n) (hsingle : exactAdmissibleMoves X f = [])
    (hpair : exactAdmissiblePairMoves X f ≠ []) :
    exactCoupledStep X f = exactCoordinatedPairStep X f := by
  simp [exactCoupledStep, hsingle]

/-- The actual engine transition strictly descends whenever either its
single-coordinate or coordinated-pair layer has an admissible move. -/
theorem exactCoupledStep_decreases_of_pair (X : Population n K)
    (f : CNF n) (hsingle : exactAdmissibleMoves X f = [])
    (hpair : exactAdmissiblePairMoves X f ≠ []) :
    informationLagrangian (exactCoupledStep X f) f <
      informationLagrangian X f := by
  rw [exactCoupledStep_uses_coordinated_fallback X f hsingle hpair]
  exact exactCoordinatedPairStep_decreases X f hpair

/-- Every nonstationary exact-spectrum transition strictly decreases the
integer Information-Lagrangian. -/
theorem exactCoupledStep_decreases (X : Population n K) (f : CNF n)
    (h : exactAdmissibleMoves X f ≠ []) :
    informationLagrangian (exactCoupledStep X f) f <
      informationLagrangian X f := by
  unfold exactCoupledStep at *
  cases hm : exactAdmissibleMoves X f with
  | nil => exact False.elim (h hm)
  | cons q qs =>
      rcases q with ⟨r, i⟩
      have hmem : (r, i) ∈ exactAdmissibleMoves X f := by simp [hm]
      have hlt : informationLagrangian (flipMember X r i) f <
          informationLagrangian X f :=
        of_decide_eq_true (List.mem_filter.mp hmem |>.2)
      exact hlt

/-- Any actual state change selected by the integrated single/pair controller
strictly decreases the exact Information-Lagrangian. -/
theorem exactCoupledStep_decreases_of_ne (X : Population n K)
    (f : CNF n) (h : exactCoupledStep X f ≠ X) :
    informationLagrangian (exactCoupledStep X f) f <
      informationLagrangian X f := by
  unfold exactCoupledStep at h ⊢
  cases hm : exactAdmissibleMoves X f with
  | nil =>
      have hpair : exactAdmissiblePairMoves X f ≠ [] := by
        intro hp
        apply h
        simp [hm, exactCoordinatedPairStep, hp]
      exact exactCoordinatedPairStep_decreases X f hpair
  | cons q qs =>
      rcases q with ⟨r, i⟩
      have hmem : (r, i) ∈ exactAdmissibleMoves X f := by simp [hm]
      have hlt : informationLagrangian (flipMember X r i) f <
          informationLagrangian X f :=
        of_decide_eq_true (List.mem_filter.mp hmem |>.2)
      exact hlt


end CoupledPopulation
end M311
