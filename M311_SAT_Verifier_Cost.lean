import M311_SAT_Witness_Verifier

/-!
# M-311 supplied-witness verification cost

This module gives an explicit unit-cost accounting for checking a supplied
Boolean assignment. It proves a linear upper bound in the number of literal
occurrences plus clauses. It does not bound the cost of finding a witness.
-/

namespace M311
namespace Complexity
namespace SAT

/-- Number of literal tests performed by a short-circuit clause scan. -/
def clauseScanCost {n : ℕ} (a : Assignment n) : Clause n → ℕ
  | [] => 0
  | l :: rest =>
      1 + if evalLiteral a l then 0 else clauseScanCost a rest

/-- Number of clause visits plus literal tests in a short-circuit CNF scan. -/
def cnfScanCost {n : ℕ} (a : Assignment n) : CNF n → ℕ
  | [] => 0
  | c :: rest =>
      1 + clauseScanCost a c +
        if evalClause a c then cnfScanCost a rest else 0

/-- Input literal count, including repeated literal occurrences. -/
def literalCount {n : ℕ} : CNF n → ℕ
  | [] => 0
  | c :: rest => c.length + literalCount rest

/-- Number of clauses in the input. -/
def clauseCount {n : ℕ} : CNF n → ℕ
  | [] => 0
  | _ :: rest => 1 + clauseCount rest

/-- A short-circuit clause scan never tests more literals than the clause has. -/
theorem clauseScanCost_le_length {n : ℕ}
    (a : Assignment n) (c : Clause n) :
    clauseScanCost a c ≤ c.length := by
  induction c with
  | nil =>
      simp [clauseScanCost]
  | cons l rest ih =>
      simp only [clauseScanCost, List.length_cons]
      split <;> omega

/-- The short-circuit scan agrees exactly with the existing CNF evaluator. -/
def scanCNF {n : ℕ} (a : Assignment n) : CNF n → Bool
  | [] => true
  | c :: rest =>
      if evalClause a c then scanCNF a rest else false

theorem scanCNF_eq_evalCNF {n : ℕ}
    (a : Assignment n) (f : CNF n) :
    scanCNF a f = evalCNF a f := by
  induction f with
  | nil =>
      rfl
  | cons c rest ih =>
      simp [scanCNF, evalCNF, ih]

/--
A supplied-witness scan performs at most one clause visit per clause
and one literal test per literal occurrence.
-/
theorem cnfScanCost_linear_bound {n : ℕ}
    (a : Assignment n) (f : CNF n) :
    cnfScanCost a f ≤ literalCount f + clauseCount f := by
  induction f with
  | nil =>
      simp [cnfScanCost, literalCount, clauseCount]
  | cons c rest ih =>
      simp only [cnfScanCost, literalCount, clauseCount]
      have hc := clauseScanCost_le_length a c
      split <;> omega

/-- The explicit cost bound is linear in the ordinary list encoding size. -/
theorem cnfScanCost_le_input_size {n : ℕ}
    (a : Assignment n) (f : CNF n) :
    cnfScanCost a f ≤
      (f.foldr (fun c acc => c.length + 1 + acc) 0) := by
  induction f with
  | nil =>
      simp [cnfScanCost]
  | cons c rest ih =>
      simp only [cnfScanCost, List.foldr]
      have hc := clauseScanCost_le_length a c
      split <;> omega

end SAT
end Complexity
end M311
