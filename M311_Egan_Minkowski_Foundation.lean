import Mathlib

namespace M311
namespace Core

/-!
Ashlynn NSIS / M-311: exact Minkowski and fixed-spectrum foundation.

The metric convention is (-,+,+,+). The four decimal eigenvalue constants
below are preserved exactly as rational values from the recovered project
source. They are data constants: this module does not claim they are the
eigenvalues of a derived operator.

The recovered source does NOT contain the original project-specific
"Egan Value" equation. We therefore keep that equation explicitly
source-dependent and do not substitute an invented formula.
-/

/-- Minkowski quadratic form with signature (-,+,+,+). -/
def minkowskiMetric (x : Fin 4 → ℚ) : ℚ :=
  -(x 0)^2 + (x 1)^2 + (x 2)^2 + (x 3)^2

theorem minkowski_metric_expansion (x : Fin 4 → ℚ) :
    minkowskiMetric x =
      -(x 0)^2 + (x 1)^2 + (x 2)^2 + (x 3)^2 := rfl

/-- The metric is unchanged by simultaneous sign reversal. -/
theorem minkowskiMetric_neg (x : Fin 4 → ℚ) :
    minkowskiMetric (fun i => -x i) = minkowskiMetric x := by
  simp [minkowskiMetric]

/-- Homogeneity of the Minkowski quadratic form. -/
theorem minkowskiMetric_scale (c : ℚ) (x : Fin 4 → ℚ) :
    minkowskiMetric (fun i => c * x i) =
      c^2 * minkowskiMetric x := by
  simp only [minkowskiMetric]
  ring

/-- Diagonal entries of the declared Minkowski metric. -/
def minkowskiBasisSign (i : Fin 4) : ℤ :=
  if i.val = 0 then -1 else 1

theorem minkowski_time_sign :
    minkowskiBasisSign 0 = -1 := by
  norm_num [minkowskiBasisSign]

theorem minkowski_spatial_sign (i : Fin 4) (h : i.val ≠ 0) :
    minkowskiBasisSign i = 1 := by
  simp [minkowskiBasisSign, h]

/-- The old Python source computed this signature-square checksum.
It equals four, but is NOT the Minkowski norm of a spacetime vector. -/
def legacySignatureSquareChecksum : ℚ :=
  ∑ i : Fin 4, (minkowskiBasisSign i : ℚ)^2

theorem legacySignatureSquareChecksum_eq_four :
    legacySignatureSquareChecksum = 4 := by
  norm_num [legacySignatureSquareChecksum, minkowskiBasisSign]

/-- A linear map preserves the Minkowski quadratic form. -/
def MinkowskiIsometry (T : (Fin 4 → ℚ) → (Fin 4 → ℚ)) : Prop :=
  ∀ x, minkowskiMetric (T x) = minkowskiMetric x

/-- A projective/rotor stage may claim metric preservation only with proof. -/
structure MinkowskiStage where
  transform : (Fin 4 → ℚ) → (Fin 4 → ℚ)
  preserves_metric : MinkowskiIsometry transform

/-- Identity is a Minkowski isometry. -/
theorem identity_minkowski_isometry :
    MinkowskiIsometry (fun x => x) := by
  intro x
  rfl

/-- Standard Clifford relation, stated as a contract over an algebra. -/
def CliffordRelation
    (A : Type) [Ring A]
    (one : A) (basis : Fin 4 → A)
    (eta : Fin 4 → Fin 4 → ℤ) : Prop :=
  ∀ i j,
    basis i * basis j + basis j * basis i =
      (2 * eta i j) • one

/-- Exact rational forms of the four fixed eigenvalue constants recovered
from the project source (12 decimal places each). -/
def fixedEigenvalue (i : Fin 4) : ℚ :=
  match i.val with
  | 0 => 1359357715149 / 1000000000000
  | 1 => 2233846552312 / 1000000000000
  | 2 => 2999208732865 / 1000000000000
  | _ => 4407586999674 / 1000000000000

theorem fixedEigenvalue_pos (i : Fin 4) :
    0 < fixedEigenvalue i := by
  fin_cases i <;> norm_num [fixedEigenvalue]

/-- Product of the four recovered fixed spectral constants. -/
def fixedEigenvalueProduct : ℚ :=
  ∏ i : Fin 4, fixedEigenvalue i

theorem fixedEigenvalueProduct_pos :
    0 < fixedEigenvalueProduct := by
  unfold fixedEigenvalueProduct
  apply Finset.prod_pos
  intro i hi
  exact fixedEigenvalue_pos i

/-- Spectral information is represented as data, not presumed advantage. -/
structure SpectralState where
  eigenvalue : ℚ
  eigenvector : Fin 4 → ℚ
  eigenspace_dimension : ℕ

/-- The original project-specific Egan Value equation is still required
from the original source notes. This type intentionally does not define it. -/
structure EganValueSpec where
  value : (Fin 4 → ℚ) → ℚ
  defining_equation : Prop

end Core
end M311
