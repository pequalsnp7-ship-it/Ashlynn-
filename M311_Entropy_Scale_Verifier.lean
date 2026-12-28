import Mathlib

/-!
# M-311 entropy scale and shorthand verifier

The project constant 0.8935 is represented exactly as 1787 / 2000.
This module treats it as an architectural entropy/alignment threshold.
It is not a SAT predicate, a probability of satisfiability, or a proof
that the population dynamics converge. Boolean witness checking and
UNSAT certification remain separate obligations.

The source material supplied for this constant does not define a
particular entropy functional. Accordingly, this module verifies a
supplied rational entropy-scale measurement against the threshold;
it does not invent an entropy formula.
-/

namespace M311
namespace Complexity
namespace Entropy

/-- Exact rational form of the M-311 shorthand value 0.8935. -/
def alignmentThreshold : ℚ := (1787 : ℚ) / 2000

/-- The threshold is exactly the decimal shorthand 0.8935. -/
theorem alignmentThreshold_exact :
    alignmentThreshold = (1787 : ℚ) / 2000 := rfl

/-- The shorthand value lies strictly between zero and one. -/
theorem alignmentThreshold_bounded :
    0 < alignmentThreshold ∧ alignmentThreshold < 1 := by
  constructor <;> norm_num [alignmentThreshold]

/-- An entropy-scale measurement is represented without floating point. -/
abbrev EntropyScale := ℚ

/-- The measurement is in the normalized entropy-scale interval [0, 1]. -/
def Normalized (entropy : EntropyScale) : Prop :=
  0 ≤ entropy ∧ entropy ≤ 1

/-- M-311 architectural alignment condition for a supplied measurement. -/
def MeetsAlignmentThreshold (entropy : EntropyScale) : Prop :=
  alignmentThreshold ≤ entropy

/--
Executable shorthand verifier. It checks only the exact rational
threshold condition; it does not check SAT/UNSAT semantics or convergence.
-/
def verifyEntropyScale (entropy : EntropyScale) : Bool :=
  decide (MeetsAlignmentThreshold entropy)

/-- The Boolean shorthand verifier is exact with respect to the contract. -/
theorem verifyEntropyScale_iff (entropy : EntropyScale) :
    verifyEntropyScale entropy = true ↔ MeetsAlignmentThreshold entropy := by
  simp [verifyEntropyScale, MeetsAlignmentThreshold]

/-- Every accepted normalized measurement is at least 0.8935. -/
theorem accepted_entropy_meets_threshold (entropy : EntropyScale)
    (h : verifyEntropyScale entropy = true) :
    alignmentThreshold ≤ entropy :=
  (verifyEntropyScale_iff entropy).mp h

/-- The verifier is monotone: raising a passing measurement keeps it passing. -/
theorem verifyEntropyScale_monotone
    (low high : EntropyScale)
    (hpass : verifyEntropyScale low = true)
    (horder : low ≤ high) :
    verifyEntropyScale high = true := by
  apply (verifyEntropyScale_iff high).mpr
  exact le_trans ((verifyEntropyScale_iff low).mp hpass) horder

/-- The exact threshold itself passes the shorthand verifier. -/
theorem alignmentThreshold_passes :
    verifyEntropyScale alignmentThreshold = true := by
  apply (verifyEntropyScale_iff alignmentThreshold).mpr
  exact le_rfl

/-- A value strictly below the threshold is rejected. -/
theorem below_alignmentThreshold_rejected
    (entropy : EntropyScale)
    (hbelow : entropy < alignmentThreshold) :
    verifyEntropyScale entropy = false := by
  have hnot : ¬ MeetsAlignmentThreshold entropy := by
    intro h
    exact (not_le_of_gt hbelow) h
  simp [verifyEntropyScale, MeetsAlignmentThreshold, hnot]

end Entropy
end Complexity
end M311
