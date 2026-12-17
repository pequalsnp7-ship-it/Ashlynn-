import Mathlib

namespace M311CharDetTest

def shiftedMatrix {m : Nat} (Q : Matrix (Fin m) (Fin m) ℝ) (μ : ℝ) :
    Matrix (Fin m) (Fin m) ℝ :=
  Q - μ • (1 : Matrix (Fin m) (Fin m) ℝ)

theorem det_shifted_fin_two_eq_zero
    (a b c d omega unstable : ℝ)
    (hChar : (a - omega * unstable) * (d - omega * unstable) - b * c = 0) :
    (shiftedMatrix (!![a, b; c, d] : Matrix (Fin 2) (Fin 2) ℝ)
      (omega * unstable)).det = 0 := by
  dsimp [shiftedMatrix]
  simp [Matrix.det_fin_two]
  linarith

theorem det_shifted_fin_two_ne_zero
    (a b c d omega unstable : ℝ)
    (hNonzero : (a - omega * unstable) * (d - omega * unstable) - b * c ≠ 0) :
    (shiftedMatrix (!![a, b; c, d] : Matrix (Fin 2) (Fin 2) ℝ)
      (omega * unstable)).det ≠ 0 := by
  intro hDetZero
  apply hNonzero
  dsimp [shiftedMatrix] at hDetZero
  simp [Matrix.det_fin_two] at hDetZero
  linarith

example :
    (shiftedMatrix ((!![3, 1; 1, 3] : Matrix (Fin 2) (Fin 2) ℤ).map Int.cast)
      (2 : ℝ)).det = 0 := by
  simp [shiftedMatrix, Matrix.det_fin_two]
  norm_num

example :
    (shiftedMatrix ((!![3, 1; 1, 3] : Matrix (Fin 2) (Fin 2) ℤ).map Int.cast)
      ((5 : ℝ) / 2)).det ≠ 0 := by
  simp [shiftedMatrix, Matrix.det_fin_two]
  norm_num

end M311CharDetTest
