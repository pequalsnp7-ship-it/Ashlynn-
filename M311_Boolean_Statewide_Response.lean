import M311_SAT_Witness_Verifier
import M311_Statewide_Response_Algebra

/-!
# Boolean-linked state-wide response

This layer connects the integer cubic response identity to actual Boolean
literal semantics. A direction is one bit per variable, so repeated
occurrences of the same variable necessarily share the same toggle bit.
-/

namespace M311
namespace GlobalResponse

open M311.Complexity.SAT

/-- Simultaneously toggle variables selected by a Boolean direction. -/
def applyDirection {n : ℕ} (a d : Assignment n) : Assignment n :=
  fun i => xor (a i) (d i)

/-- Integer indicator that a literal is false in an assignment. -/
def literalFalseIndicator {n : ℕ} (a : Assignment n)
    (l : Literal n) : ℤ :=
  if evalLiteral a l then 0 else 1

/-- Toggling a variable complements the falsity indicator of either
polarity of a literal over the exact integers. -/
theorem literal_false_indicator_after_toggle
    {n : ℕ} (a d : Assignment n) (l : Literal n) :
    literalFalseIndicator (applyDirection a d) l =
      toggledIndicator (literalFalseIndicator a l)
        (if d l.varIndex then 1 else 0) := by
  cases hdir : d l.varIndex <;>
    cases hbit : a l.varIndex <;>
    cases hpol : l.isPositive <;>
    simp [literalFalseIndicator, applyDirection, toggledIndicator,
      evalLiteral, hdir, hbit, hpol, Bool.xor]

/-- The exact integer clause-violation indicator for a three-literal
clause is the product of its three literal-falsity indicators. -/
def clauseViolationIndicator {n : ℕ} (a : Assignment n)
    (l₁ l₂ l₃ : Literal n) : ℤ :=
  literalFalseIndicator a l₁ *
    literalFalseIndicator a l₂ *
    literalFalseIndicator a l₃

/-- Boolean semantics and the integer product indicator agree exactly. -/
theorem clause_violation_indicator_eq
    {n : ℕ} (a : Assignment n) (l₁ l₂ l₃ : Literal n) :
    clauseViolationIndicator a l₁ l₂ l₃ =
      (if evalClause a [l₁, l₂, l₃] then 0 else 1) := by
  cases h₁ : evalLiteral a l₁ <;>
    cases h₂ : evalLiteral a l₂ <;>
    cases h₃ : evalLiteral a l₃ <;>
    simp [clauseViolationIndicator, literalFalseIndicator,
      evalClause, h₁, h₂, h₃]

/-- The exact response of a 3-literal clause under a legal variable-level
direction equals the change in its Boolean violation indicator. Repeated
variables are handled correctly because each occurrence reads the same
assignment-direction bit at its variable index. -/
theorem three_literal_clause_response_is_boolean_delta
    {n : ℕ} (a d : Assignment n) (l₁ l₂ l₃ : Literal n) :
    clauseResponse
      (literalFalseIndicator a l₁)
      (literalFalseIndicator a l₂)
      (literalFalseIndicator a l₃)
      (if d l₁.varIndex then 1 else 0)
      (if d l₂.varIndex then 1 else 0)
      (if d l₃.varIndex then 1 else 0)
      =
      (if evalClause (applyDirection a d) [l₁, l₂, l₃]
        then 0 else 1) -
      (if evalClause a [l₁, l₂, l₃] then 0 else 1) := by
  calc
    _ = clauseViolationIndicator (applyDirection a d) l₁ l₂ l₃ -
        clauseViolationIndicator a l₁ l₂ l₃ := by
      simp only [clauseResponse, clauseViolationIndicator]
      rw [literal_false_indicator_after_toggle a d l₁,
        literal_false_indicator_after_toggle a d l₂,
        literal_false_indicator_after_toggle a d l₃]
      rfl
    _ = (if evalClause (applyDirection a d) [l₁, l₂, l₃]
          then 0 else 1) -
        (if evalClause a [l₁, l₂, l₃] then 0 else 1) := by
      rw [clause_violation_indicator_eq (applyDirection a d) l₁ l₂ l₃,
        clause_violation_indicator_eq a l₁ l₂ l₃]

end GlobalResponse
end M311
