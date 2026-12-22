import Mathlib

/-!
# Exact cubic response identity for a coordinated 3-CNF direction

This file proves the algebraic expansion used by the state-wide response
derivation. It does not assert that a decreasing direction always exists.
-/

namespace M311
namespace GlobalResponse

/-- One falsity indicator after a Boolean-variable toggle. -/
def toggledIndicator (u a : ℤ) : ℤ :=
  u + a * (1 - 2 * u)

/-- Exact change in the violation indicator of a three-literal clause. -/
def clauseResponse (u v w a b c : ℤ) : ℤ :=
  toggledIndicator u a * toggledIndicator v b *
    toggledIndicator w c - u * v * w

/-- The full multilinear response: linear, pair-interaction, and cubic
terms. No interaction term is omitted. -/
def expandedClauseResponse (u v w a b c : ℤ) : ℤ :=
  a * (1 - 2 * u) * v * w +
  b * (1 - 2 * v) * u * w +
  c * (1 - 2 * w) * u * v +
  a * b * (1 - 2 * u) * (1 - 2 * v) * w +
  a * c * (1 - 2 * u) * (1 - 2 * w) * v +
  b * c * (1 - 2 * v) * (1 - 2 * w) * u +
  a * b * c * (1 - 2 * u) * (1 - 2 * v) * (1 - 2 * w)

/-- Exact identity over integers, valid for arbitrary integer inputs.
For Boolean falsity/toggle indicators, this is precisely the coordinated
three-literal clause-violation change. -/
theorem clause_response_exact_expansion
    (u v w a b c : ℤ) :
    clauseResponse u v w a b c =
      expandedClauseResponse u v w a b c := by
  simp [clauseResponse, expandedClauseResponse, toggledIndicator]
  ring

end GlobalResponse
end M311
