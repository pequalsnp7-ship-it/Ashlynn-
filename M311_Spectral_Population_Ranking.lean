import Mathlib

namespace M311
namespace Population

/-!
Run46-compatible ranking contract.

The executable Python certificate checker builds the exact integer additive-IHO
matrix, checks the proposed Jacobi vector with exact dyadic rational residuals,
and emits conservative top-eigenspace alignment/separation lower bounds.
This Lean file formalizes how those bounds participate in population survival.
It does NOT claim to kernel-check the Python numerical certificate generator.
-/

/-- Exact lower bounds emitted by the Run46 eigenspace certificate checker. -/
structure EigenspaceParticipationBounds where
  matrixSha256 : String
  alignmentLower : ℚ
  spectralSeparationLower : ℚ
  alignmentNonnegative : 0 ≤ alignmentLower
  separationNonnegative : 0 ≤ spectralSeparationLower

/-- Population coordinates used by the Run46 nondominated survival relation. -/
structure RankedCandidate where
  clauseViolations : ℕ
  couplingEnergy : ℤ
  eigenspace : EigenspaceParticipationBounds

/--
The within-front key puts certified eigenspace alignment first, separation
second, then clause violations and exact IHO coupling energy.
-/
def rankKey (c : RankedCandidate) : (ℚ × ℚ) × (ℕ × ℤ) :=
  ((-c.eigenspace.alignmentLower,
    -c.eigenspace.spectralSeparationLower),
   (c.clauseViolations, c.couplingEnergy))

/-- Pareto no-worse relation: violations/energy minimized, spectral bounds maximized. -/
def paretoNoWorse (a b : RankedCandidate) : Prop :=
  a.clauseViolations ≤ b.clauseViolations ∧
  a.couplingEnergy ≤ b.couplingEnergy ∧
  b.eigenspace.alignmentLower ≤ a.eigenspace.alignmentLower ∧
  b.eigenspace.spectralSeparationLower ≤ a.eigenspace.spectralSeparationLower

/-- Strict improvement on at least one of the four survival dimensions. -/
def paretoStrictlyBetter (a b : RankedCandidate) : Prop :=
  a.clauseViolations < b.clauseViolations ∨
  a.couplingEnergy < b.couplingEnergy ∨
  a.eigenspace.alignmentLower < b.eigenspace.alignmentLower ∨
  a.eigenspace.spectralSeparationLower < b.eigenspace.spectralSeparationLower

def paretoDominates (a b : RankedCandidate) : Prop :=
  paretoNoWorse a b ∧ paretoStrictlyBetter a b

theorem alignment_is_primary_rank_coordinate (c : RankedCandidate) :
    (rankKey c).1.1 = -c.eigenspace.alignmentLower := rfl

theorem separation_is_secondary_rank_coordinate (c : RankedCandidate) :
    (rankKey c).1.2 = -c.eigenspace.spectralSeparationLower := rfl

theorem stronger_alignment_precedes_within_front
    (a b : RankedCandidate)
    (h : b.eigenspace.alignmentLower < a.eigenspace.alignmentLower) :
    (rankKey a).1.1 < (rankKey b).1.1 := by
  simp [rankKey]
  linarith

theorem stronger_separation_precedes_when_alignment_equal
    (a b : RankedCandidate)
    (hAlign : a.eigenspace.alignmentLower = b.eigenspace.alignmentLower)
    (hSep : b.eigenspace.spectralSeparationLower <
      a.eigenspace.spectralSeparationLower) :
    (rankKey a).1.1 = (rankKey b).1.1 ∧
      (rankKey a).1.2 < (rankKey b).1.2 := by
  simp [rankKey, hAlign]
  constructor
  · rfl
  · linarith

theorem pareto_dominance_preserves_spectral_bounds
    (a b : RankedCandidate) (h : paretoDominates a b) :
    b.eigenspace.alignmentLower ≤ a.eigenspace.alignmentLower ∧
    b.eigenspace.spectralSeparationLower ≤ a.eigenspace.spectralSeparationLower :=
  ⟨h.1.2.2.1, h.1.2.2.2⟩

theorem eigenspace_bounds_nonnegative (c : RankedCandidate) :
    0 ≤ c.eigenspace.alignmentLower ∧
    0 ≤ c.eigenspace.spectralSeparationLower :=
  ⟨c.eigenspace.alignmentNonnegative, c.eigenspace.separationNonnegative⟩

end Population
end M311
