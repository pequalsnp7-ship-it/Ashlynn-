import M311_SAT_Model_Count

/-!
# Canonical finite-set interface for exact SAT counting.

The external fixed-width counting formalization uses finite-set clauses and
finite-set CNFs. M-311 stores clauses and formulas as lists. This module
normalizes those lists without changing their Boolean semantics or model
count, so a future machine-level counting bridge has an explicit interface.
-/

namespace M311
namespace Complexity
namespace SAT
namespace Canonical

abbrev CanonicalClause (n : ℕ) := Finset (Literal n)
abbrev CanonicalCNF (n : ℕ) := Finset (CanonicalClause n)

def normalizeClause {n : ℕ} (c : Clause n) : CanonicalClause n :=
  c.toFinset

def normalizeCNF {n : ℕ} (f : CNF n) : CanonicalCNF n :=
  (f.map normalizeClause).toFinset

def evalClause {n : ℕ} (a : Assignment n) (c : CanonicalClause n) : Bool :=
  decide (∃ l ∈ c, M311.Complexity.SAT.evalLiteral a l = true)

def evalCNF {n : ℕ} (a : Assignment n) (f : CanonicalCNF n) : Bool :=
  decide (∀ c ∈ f, evalClause a c = true)

/-- Finite-set normalization preserves the truth value of each list clause. -/
theorem evalClause_normalize {n : ℕ} (a : Assignment n) (c : Clause n) :
    evalClause a (normalizeClause c) =
      M311.Complexity.SAT.evalClause a c := by
  unfold evalClause normalizeClause
  simp only [Finset.mem_toFinset]
  have h :
      (∃ l ∈ c, M311.Complexity.SAT.evalLiteral a l = true) ↔
        M311.Complexity.SAT.evalClause a c = true := by
    simpa [M311.Complexity.SAT.ClauseSatisfied] using
      (M311.Complexity.SAT.evalClause_correct a c).symm
  cases hval : M311.Complexity.SAT.evalClause a c <;> simp [h, hval]

/-- Finite-set normalization preserves the truth value of the complete CNF. -/
theorem evalCNF_normalize {n : ℕ} (a : Assignment n) (f : CNF n) :
    evalCNF a (normalizeCNF f) =
      M311.Complexity.SAT.evalCNF a f := by
  change
    decide (∀ c' ∈ (f.map normalizeClause).toFinset,
      evalClause a c' = true) =
      M311.Complexity.SAT.evalCNF a f
  have hmem :
      (∀ c' ∈ (f.map normalizeClause).toFinset,
        evalClause a c' = true) ↔
      (∀ c ∈ f, M311.Complexity.SAT.evalClause a c = true) := by
    constructor
    · intro h c hc
      have hnormalized :
          normalizeClause c ∈ (f.map normalizeClause).toFinset := by
        simp [List.mem_toFinset, List.mem_map, hc]
      simpa only [evalClause_normalize] using
        h (normalizeClause c) hnormalized
    · intro h c' hc'
      rcases (List.mem_map.mp (List.mem_toFinset.mp hc')) with
        ⟨c, hc, rfl⟩
      rw [evalClause_normalize]
      exact h c hc
  have htruth :
      (∀ c ∈ f, M311.Complexity.SAT.evalClause a c = true) ↔
        M311.Complexity.SAT.evalCNF a f = true := by
    constructor
    · intro h
      apply M311.Complexity.SAT.evalCNF_correct.mpr
      intro c hc
      exact (M311.Complexity.SAT.evalClause_correct a c).mp (h c hc)
    · intro h c hc
      exact (M311.Complexity.SAT.evalClause_correct a c).mpr
        ((M311.Complexity.SAT.evalCNF_correct a f).mp h c hc)
  cases hval : M311.Complexity.SAT.evalCNF a f <;>
    simp [hmem, htruth, hval]

/-- Exact model count in the canonical finite-set representation. -/
def modelCount {n : ℕ} (f : CanonicalCNF n) : ℕ :=
  (Finset.univ.filter fun a : Assignment n => evalCNF a f = true).card

/-- List and canonical finite-set representations have exactly the same
number of satisfying assignments. -/
theorem modelCount_normalize {n : ℕ} (f : CNF n) :
    modelCount (normalizeCNF f) = M311.Complexity.SAT.modelCount f := by
  unfold modelCount M311.Complexity.SAT.modelCount
    M311.Complexity.SAT.satisfyingAssignments
  congr 1
  ext a
  simp [evalCNF_normalize, M311.Complexity.SAT.checkWitness]

end Canonical
end SAT
end Complexity
end M311
