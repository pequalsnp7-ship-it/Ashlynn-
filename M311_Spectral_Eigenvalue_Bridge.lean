import Mathlib

/-!
Ashlynn NSIS / M-311 — exact eigenpair-to-interval bridge.

This module isolates the algebraic consequence of an exact eigenpair and
quadratic-form enclosure. It does not assume floating-point Jacobi output is
certified, and it does not manufacture the M-311 operator-specific bounds.
Those remain explicit premises until derived from the exact additive-IHO
operator.
-/

namespace M311
namespace Spectral

/-- Matrix-vector multiplication over a finite real coordinate space. -/
def matVec {n : Nat} (Q : Fin n → Fin n → ℝ) (v : Fin n → ℝ)
    (i : Fin n) : ℝ :=
  ∑ j : Fin n, Q i j * v j

/-- Squared Euclidean norm, expressed as an exact finite sum. -/
def normSq {n : Nat} (v : Fin n → ℝ) : ℝ :=
  ∑ i : Fin n, v i * v i

/-- Quadratic form associated with Q. -/
def quadraticForm {n : Nat} (Q : Fin n → Fin n → ℝ)
    (v : Fin n → ℝ) : ℝ :=
  ∑ i : Fin n, v i * matVec Q v i

/-- An exact eigenpair identifies the quadratic form with lam times norm squared. -/
theorem quadraticForm_eq_eigenvalue_mul_normSq
    {n : Nat} (Q : Fin n → Fin n → ℝ) (v : Fin n → ℝ) (lam : ℝ)
    (hEigen : ∀ i : Fin n, matVec Q v i = lam * v i) :
    quadraticForm Q v = lam * normSq v := by
  unfold quadraticForm normSq
  calc
    (∑ i : Fin n, v i * matVec Q v i) =
        ∑ i : Fin n, lam * (v i * v i) := by
      apply Finset.sum_congr rfl
      intro i hi
      rw [hEigen i]
      ring
    _ = lam * ∑ i : Fin n, v i * v i := by
      rw [Finset.mul_sum]

/-- Exact eigenvalue interval consequence of quadratic-form bounds. -/
theorem eigenvalue_mem_interval_of_quadratic_bounds
    {n : Nat} (Q : Fin n → Fin n → ℝ) (v : Fin n → ℝ)
    (lam Δ : ℝ)
    (hEigen : ∀ i : Fin n, matVec Q v i = lam * v i)
    (hNorm : 0 < normSq v)
    (hLower : 0 ≤ quadraticForm Q v)
    (hUpper : quadraticForm Q v ≤ (2 * Δ) * normSq v) :
    0 ≤ lam ∧ lam ≤ 2 * Δ := by
  have hIdentity := quadraticForm_eq_eigenvalue_mul_normSq Q v lam hEigen
  rw [hIdentity] at hLower hUpper
  constructor <;> nlinarith

/-- Proof-carrying exact interval certificate for one eigenpair. -/
structure EigenvalueIntervalCertificate
    {n : Nat} (Q : Fin n → Fin n → ℝ) (v : Fin n → ℝ)
    (lam Δ : ℝ) : Prop where
  eigen : ∀ i : Fin n, matVec Q v i = lam * v i
  nonzero : 0 < normSq v
  lower : 0 ≤ quadraticForm Q v
  upper : quadraticForm Q v ≤ (2 * Δ) * normSq v

theorem certificate_sound
    {n : Nat} (Q : Fin n → Fin n → ℝ) (v : Fin n → ℝ)
    (lam Δ : ℝ)
    (h : EigenvalueIntervalCertificate Q v lam Δ) :
    0 ≤ lam ∧ lam ≤ 2 * Δ :=
  eigenvalue_mem_interval_of_quadratic_bounds
    Q v lam Δ h.eigen h.nonzero h.lower h.upper

end Spectral
end M311
