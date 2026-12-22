import M311_CNF_Population_Response_Aggregation

/-!
# Formula-indexed response tensor

The tensor is derived from the current Boolean assignment and the exact
signed clause multiset. It is not an independently supplied controller
signal. Its evaluation recovers the exact Boolean response, including all
linear, pair, and cubic interaction terms. Repeated variables remain
sound because each occurrence reads the same variable-level direction bit.
This establishes formula/state coupling at the Boolean response layer;
transport into PHG/IHO/SEB state is a separate obligation.
-/

namespace M311
namespace GlobalResponse

open M311.Complexity.SAT

/-- Seven coefficients of the exact three-literal response polynomial. -/
structure ClauseResponseTensor where
  linearLeft : ℤ
  linearMiddle : ℤ
  linearRight : ℤ
  pairLeftMiddle : ℤ
  pairLeftRight : ℤ
  pairMiddleRight : ℤ
  cubic : ℤ
  deriving DecidableEq, Repr

/-- Evaluate the complete multilinear response polynomial. -/
def evaluateResponseTensor (T : ClauseResponseTensor)
    (a b c : ℤ) : ℤ :=
  a * T.linearLeft +
  b * T.linearMiddle +
  c * T.linearRight +
  a * b * T.pairLeftMiddle +
  a * c * T.pairLeftRight +
  b * c * T.pairMiddleRight +
  a * b * c * T.cubic

/-- Derive the tensor from falsity indicators of the current signed clause. -/
def deriveClauseResponseTensor (A : Assignment n)
    (C : ThreeClause n) : ClauseResponseTensor :=
  let u := literalFalseIndicator A C.left
  let v := literalFalseIndicator A C.middle
  let w := literalFalseIndicator A C.right
  ⟨(1 - 2 * u) * v * w,
   (1 - 2 * v) * u * w,
   (1 - 2 * w) * u * v,
   (1 - 2 * u) * (1 - 2 * v) * w,
   (1 - 2 * u) * (1 - 2 * w) * v,
   (1 - 2 * v) * (1 - 2 * w) * u,
   (1 - 2 * u) * (1 - 2 * v) * (1 - 2 * w)⟩

/-- Each derived clause coefficient has magnitude at most one.
The bound follows from Boolean falsity indicators; it is independent of
the number of variables and does not rely on floating-point arithmetic. -/
theorem derived_clause_tensor_coefficients_bounded
    (A : Assignment n) (C : ThreeClause n) :
    Int.natAbs (deriveClauseResponseTensor A C).linearLeft ≤ 1 ∧
    Int.natAbs (deriveClauseResponseTensor A C).linearMiddle ≤ 1 ∧
    Int.natAbs (deriveClauseResponseTensor A C).linearRight ≤ 1 ∧
    Int.natAbs (deriveClauseResponseTensor A C).pairLeftMiddle ≤ 1 ∧
    Int.natAbs (deriveClauseResponseTensor A C).pairLeftRight ≤ 1 ∧
    Int.natAbs (deriveClauseResponseTensor A C).pairMiddleRight ≤ 1 ∧
    Int.natAbs (deriveClauseResponseTensor A C).cubic ≤ 1 := by
  have hu : literalFalseIndicator A C.left = 0 ∨
      literalFalseIndicator A C.left = 1 := by
    unfold literalFalseIndicator
    split <;> simp_all
  have hv : literalFalseIndicator A C.middle = 0 ∨
      literalFalseIndicator A C.middle = 1 := by
    unfold literalFalseIndicator
    split <;> simp_all
  have hw : literalFalseIndicator A C.right = 0 ∨
      literalFalseIndicator A C.right = 1 := by
    unfold literalFalseIndicator
    split <;> simp_all
  rcases hu with hu | hu <;>
    rcases hv with hv | hv <;>
    rcases hw with hw | hw <;>
    simp [deriveClauseResponseTensor, hu, hv, hw] <;> norm_num

/-- The formula tensor retains one derived tensor for every clause occurrence. -/
def deriveFormulaResponseTensor (A : Assignment n)
    (F : ThreeCNF n) : List ClauseResponseTensor :=
  F.map (deriveClauseResponseTensor A)

/-- Evaluate the formula-indexed tensor under a variable-level direction. -/
def evaluateFormulaResponseTensor (A D : Assignment n)
    (F : ThreeCNF n) : ℤ :=
  (F.map fun C =>
    evaluateResponseTensor (deriveClauseResponseTensor A C)
      (if D C.left.varIndex then 1 else 0)
      (if D C.middle.varIndex then 1 else 0)
      (if D C.right.varIndex then 1 else 0)).sum

/-- For one clause, the derived tensor evaluates to the exact Boolean
violation delta. This includes repeated-variable clauses. -/
theorem derived_clause_tensor_is_exact
    (A D : Assignment n) (C : ThreeClause n) :
    evaluateResponseTensor (deriveClauseResponseTensor A C)
      (if D C.left.varIndex then 1 else 0)
      (if D C.middle.varIndex then 1 else 0)
      (if D C.right.varIndex then 1 else 0) =
    clauseResponse
      (literalFalseIndicator A C.left)
      (literalFalseIndicator A C.middle)
      (literalFalseIndicator A C.right)
      (if D C.left.varIndex then 1 else 0)
      (if D C.middle.varIndex then 1 else 0)
      (if D C.right.varIndex then 1 else 0) := by
  rw [clause_response_exact_expansion]
  simp [evaluateResponseTensor, deriveClauseResponseTensor,
    expandedClauseResponse]

/-- Formula tensor evaluation is exactly the CNF response polynomial. -/
theorem derived_formula_tensor_is_exact
    (A D : Assignment n) (F : ThreeCNF n) :
    evaluateFormulaResponseTensor A D F = cnfResponse A D F := by
  induction F with
  | nil =>
      simp [evaluateFormulaResponseTensor, deriveFormulaResponseTensor,
        cnfResponse]
  | cons C Cs ih =>
      simp [evaluateFormulaResponseTensor, deriveFormulaResponseTensor,
        cnfResponse, derived_clause_tensor_is_exact, ih]

end GlobalResponse
end M311
