import Mathlib

/-!
# M-311 polynomial rank and bit-cost closure

This module proves the composition theorem needed for a polynomial runtime
claim. It deliberately separates the mathematical obligations from their
instantiation by the real M-311 implementation.

An application must still prove:
* its actual initial rank is polynomial in Boolean input length;
* its actual per-transition bit cost is polynomial in that length;
* the actual nonterminal transition relation decreases that rank.

No recurrence, rank formula, or arithmetic-cost bound is invented here.
-/

namespace M311
namespace Complexity
namespace PolynomialRuntime

/-- A function is polynomially bounded when dominated by C*(n+1)^k. -/
def IsPolynomiallyBounded (f : ℕ → ℕ) : Prop :=
  ∃ C k : ℕ, ∀ n, f n ≤ C * (n + 1) ^ k

/-- Products of polynomially bounded functions remain polynomially bounded. -/
theorem polynomial_product
    {f g : ℕ → ℕ}
    (hf : IsPolynomiallyBounded f)
    (hg : IsPolynomiallyBounded g) :
    IsPolynomiallyBounded (fun n => f n * g n) := by
  rcases hf with ⟨C, k, hC⟩
  rcases hg with ⟨D, m, hD⟩
  refine ⟨C * D, k + m, ?_⟩
  intro n
  calc
    f n * g n ≤ (C * (n + 1) ^ k) * (D * (n + 1) ^ m) :=
      Nat.mul_le_mul (hC n) (hD n)
    _ = (C * D) * (n + 1) ^ (k + m) := by
      rw [pow_add]
      ring

/-- The runtime envelope is transition count times worst-case step bit cost. -/
def RuntimeEnvelope (rankBound stepBitCost : ℕ → ℕ) : ℕ → ℕ :=
  fun n => rankBound n * stepBitCost n

/--
If the number of nonterminal transitions and the bit cost of each transition
are both polynomially bounded, their product is polynomially bounded.
This is the composition step; the two application-specific bounds must be
proved from the actual M-311 state and recurrence.
-/
theorem polynomial_runtime_from_rank_and_step_cost
    {rankBound stepBitCost : ℕ → ℕ}
    (hrank : IsPolynomiallyBounded rankBound)
    (hstep : IsPolynomiallyBounded stepBitCost) :
    IsPolynomiallyBounded (RuntimeEnvelope rankBound stepBitCost) := by
  exact polynomial_product hrank hstep

/--
A concrete application supplies the two functions measured against Boolean
input length, together with proofs of their polynomial bounds. This structure
does not turn assumptions into theorems: its fields are explicit obligations.
-/
structure PolynomialRuntimeCertificate where
  initialRank : ℕ → ℕ
  transitionBitCost : ℕ → ℕ
  initialRankPolynomial : IsPolynomiallyBounded initialRank
  transitionBitCostPolynomial : IsPolynomiallyBounded transitionBitCost

/-- Extract the polynomial total-runtime bound from a completed certificate. -/
theorem certified_runtime_is_polynomial
    (certificate : PolynomialRuntimeCertificate) :
    IsPolynomiallyBounded
      (RuntimeEnvelope certificate.initialRank certificate.transitionBitCost) :=
  polynomial_runtime_from_rank_and_step_cost
    certificate.initialRankPolynomial
    certificate.transitionBitCostPolynomial

end PolynomialRuntime
end Complexity
end M311
