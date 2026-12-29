import Mathlib

namespace SEB

/-- Exact SEB threshold: 580.0 + 8.8 = 588.8 bits. -/
def baseCapacity : ℚ := 580
def rgResidual   : ℚ := 44 / 5
def Θ_SEB        : ℚ := baseCapacity + rgResidual

theorem seb_threshold_value :
    Θ_SEB = 2944 / 5 := by
  norm_num [Θ_SEB, baseCapacity, rgResidual]

theorem seb_threshold_decimal :
    Θ_SEB = 588.8 := by
  norm_num [Θ_SEB, baseCapacity, rgResidual]

theorem seb_threshold_pos :
    0 < Θ_SEB := by
  rw [seb_threshold_value]
  norm_num

theorem threshold_reachable
    {State : Type}
    (ρ : ℕ → State)
    (coordinateDistanceBits : State → ℚ)
    (h_decay :
      ∀ ε : ℚ, 0 < ε →
        ∃ N : ℕ, ∀ n ≥ N,
          coordinateDistanceBits (ρ n) < ε) :
    ∃ n : ℕ,
      coordinateDistanceBits (ρ n) ≤ Θ_SEB := by
  obtain ⟨N, hN⟩ := h_decay Θ_SEB seb_threshold_pos
  refine ⟨N, ?_⟩
  exact le_of_lt (hN N (le_refl N))

theorem threshold_reachable_decimal
    {State : Type}
    (ρ : ℕ → State)
    (coordinateDistanceBits : State → ℚ)
    (h_decay :
      ∀ ε : ℚ, 0 < ε →
        ∃ N : ℕ, ∀ n ≥ N,
          coordinateDistanceBits (ρ n) < ε) :
    ∃ n : ℕ,
      coordinateDistanceBits (ρ n) ≤ 5888 / 10 := by
  obtain ⟨N, hN⟩ := h_decay (5888 / 10) (by norm_num)
  refine ⟨N, ?_⟩
  exact le_of_lt (hN N (le_refl N))

theorem threshold_representations :
    Θ_SEB = 2944 / 5 ∧ Θ_SEB = 5888 / 10 := by
  constructor
  · exact seb_threshold_value
  · norm_num [Θ_SEB, baseCapacity, rgResidual]

end SEB
