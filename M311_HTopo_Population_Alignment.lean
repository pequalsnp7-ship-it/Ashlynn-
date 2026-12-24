import M311_Population_Spectral_SEB
import M311_HTopo_Alignment

/-!
# Population-derived H_topo alignment measurement

This module operationalizes the H_topo measurement from the exact
consensus eigenspace already defined for the M-311 population. For each
Boolean coordinate, the absolute consensus amplitude measures the
population's net alignment on that coordinate. The score is the mean
absolute consensus amplitude divided by the maximum possible amplitude
K*n. It is an architecture-alignment statistic only; it is not a SAT
predicate, witness test, or proof of global convergence.

The zero-dimensional/empty-population case is assigned score zero so the
definition is total.
-/

namespace M311
namespace Alignment

open M311.PopulationSpectrum

/-- Sum of absolute consensus amplitudes across all Boolean coordinates. -/
def consensusAlignmentNumerator {n K : ℕ}
    (X : Fin K → Fin n → Bool) : ℕ :=
  ∑ i : Fin n, Int.natAbs (consensusAmplitude X i)

/-- Exact rational population alignment score in [conceptual] unit scale.
The denominator is the maximum K*n consensus magnitude. -/
def consensusAlignmentScore {n K : ℕ}
    (X : Fin K → Fin n → Bool) : ℚ :=
  if K * n = 0 then 0
  else (consensusAlignmentNumerator X : ℚ) / (K * n : ℚ)

/-- The measured population alignment meets the exact M-311 threshold. -/
def PopulationMeetsHTopo {n K : ℕ}
    (X : Fin K → Fin n → Bool) : Prop :=
  MeetsHTopo (consensusAlignmentScore X)

/-- The measurement is exactly zero when there are no population-coordinate
pairs to measure. -/
theorem consensusAlignmentScore_zero_degenerate
    {n K : ℕ} (h : K * n = 0) (X : Fin K → Fin n → Bool) :
    consensusAlignmentScore X = 0 := by
  simp [consensusAlignmentScore, h]

/-- In a non-degenerate population, the score is exactly the normalized
sum of absolute consensus-eigenspace amplitudes. -/
theorem consensusAlignmentScore_exact
    {n K : ℕ} (h : K * n ≠ 0) (X : Fin K → Fin n → Bool) :
    consensusAlignmentScore X =
      (consensusAlignmentNumerator X : ℚ) / (K * n : ℚ) := by
  simp [consensusAlignmentScore, h]

/-- The population gate is precisely the rational H_topo comparison. -/
theorem population_meets_iff
    {n K : ℕ} (X : Fin K → Fin n → Bool) :
    PopulationMeetsHTopo X ↔
      H_topo ≤ consensusAlignmentScore X := by
  rfl

/-- Passing the population alignment gate gives a nonnegative exact
rational margin above H_topo. -/
theorem population_alignment_margin
    {n K : ℕ} (X : Fin K → Fin n → Bool)
    (h : PopulationMeetsHTopo X) :
    0 ≤ consensusAlignmentScore X - H_topo := by
  exact (meets_iff_nonnegative_margin _).mp h

end Alignment
end M311
