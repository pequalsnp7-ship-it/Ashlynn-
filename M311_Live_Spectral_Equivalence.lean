import Mathlib
import M311_Bitcoin_Entry11_Frequency_IHO_SEB

/-!
Ashlynn NSIS / M-311 — Live Spectral Equivalence milestone.

This module proves the exact finite-matrix Cayley spectral criterion over ℝ.
It deliberately accepts the live operator as a matrix argument: the currently
connected repository contains the Entry-11 controller module, but not the
Run-41 CombinedMember / additive-incidence source modules needed to construct
that matrix here. No graph-eigenvalue-to-frequency law is asserted.
-/

namespace M311.LiveSpectralEquivalence

/-- Positive rational Cayley multipliers with the exact reciprocal invariant. -/
structure CayleyPair where
  stable : ℚ
  unstable : ℚ
  stable_pos : 0 < stable
  unstable_pos : 0 < unstable
  reciprocal : stable * unstable = 1

/-- Real eigenvalue predicate, expressed by a nonzero eigenvector. -/
def IsEigenvalue {m : Nat}
    (Q : Matrix (Fin m) (Fin m) ℝ) (μ : ℝ) : Prop :=
  ∃ v : Fin m → ℝ, v ≠ 0 ∧ Q.mulVec v = μ • v

/-- The shifted matrix whose singularity tests spectral membership. -/
def shiftedOperator {m : Nat}
    (Q : Matrix (Fin m) (Fin m) ℝ) (μ : ℝ) :
    Matrix (Fin m) (Fin m) ℝ :=
  Q - μ • (1 : Matrix (Fin m) (Fin m) ℝ)

/-- Over ℝ, μ is an eigenvalue exactly when Q - μI is singular. -/
theorem eigenvalue_iff_det_shifted_eq_zero {m : Nat}
    (Q : Matrix (Fin m) (Fin m) ℝ) (μ : ℝ) :
    IsEigenvalue Q μ ↔ (shiftedOperator Q μ).det = 0 := by
  constructor
  · rintro ⟨v, hvNe, hvEig⟩
    apply (Matrix.exists_mulVec_eq_zero_iff).mp
    refine ⟨v, hvNe, ?_⟩
    simp [shiftedOperator, Matrix.sub_mulVec, Matrix.smul_mulVec,
      Matrix.one_mulVec, hvEig]
  · intro hDetZero
    obtain ⟨v, hvNe, hvKernel⟩ :=
      (Matrix.exists_mulVec_eq_zero_iff).mpr hDetZero
    refine ⟨v, hvNe, ?_⟩
    have hSub : Q.mulVec v - μ • v = 0 := by
      simpa [shiftedOperator, Matrix.sub_mulVec, Matrix.smul_mulVec,
        Matrix.one_mulVec] using hvKernel
    exact sub_eq_zero.mp hSub

/-- Cayley bridge criterion for a supplied live real operator.
    A zero determinant proves spectral membership only; it does not select
    a mode or establish a frequency-update law. -/
theorem m311_live_spectral_frequency_bridge_iff {m : Nat}
    (Q : Matrix (Fin m) (Fin m) ℝ)
    (omega : ℝ) (pair : CayleyPair) :
    (shiftedOperator Q (omega * (pair.unstable : ℝ))).det = 0 ↔
      IsEigenvalue Q (omega * (pair.unstable : ℝ)) := by
  exact (eigenvalue_iff_det_shifted_eq_zero Q
    (omega * (pair.unstable : ℝ))).symm

/-- Falsification direction: a nonzero determinant rejects this linear bridge. -/
theorem nonzero_determinant_falsifies_linear_bridge {m : Nat}
    (Q : Matrix (Fin m) (Fin m) ℝ)
    (omega : ℝ) (pair : CayleyPair)
    (hdet : (shiftedOperator Q (omega * (pair.unstable : ℝ))).det ≠ 0) :
    ¬ IsEigenvalue Q (omega * (pair.unstable : ℝ)) := by
  intro hEig
  have hzero :=
    (eigenvalue_iff_det_shifted_eq_zero Q
      (omega * (pair.unstable : ℝ))).mp hEig
  exact hdet hzero

end M311.LiveSpectralEquivalence
