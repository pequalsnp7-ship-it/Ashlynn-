import M311_SAT_Witness_Verifier

/-!
# Ashlynn NSIS: independently checkable resolution refutations

A resolution derivation is a proof object built only from input clauses and
sound binary resolution steps. Deriving the empty clause proves UNSAT.
The checker is proof-carrying: no search, hidden witness, or trusted axiom is
used in the soundness theorem. This establishes the UNSAT certificate
verification boundary, not a polynomial bound on finding short refutations.
-/

namespace M311
namespace Complexity
namespace SAT

/-- Keep every literal except the selected pivot literal. -/
def removeLiteral {n : ℕ} (target : Literal n) (c : Clause n) : Clause n :=
  c.filter (fun l => l != target)

theorem mem_removeLiteral_iff {n : ℕ}
    (target l : Literal n) (c : Clause n) :
    l ∈ removeLiteral target c ↔ l ∈ c ∧ l ≠ target := by
  simp [removeLiteral]

/-- Positive and negative forms of a resolution pivot. -/
def positivePivot {n : ℕ} (v : Fin n) : Literal n := ⟨v, true⟩
def negativePivot {n : ℕ} (v : Fin n) : Literal n := ⟨v, false⟩

/-- The resolvent removes the positive pivot from the left parent and the
    negative pivot from the right parent. -/
def resolveClause {n : ℕ}
    (left right : Clause n) (v : Fin n) : Clause n :=
  removeLiteral (positivePivot v) left ++
    removeLiteral (negativePivot v) right

/-- The two polarities of a variable cannot both be true. -/
theorem opposite_literals_conflict {n : ℕ}
    (a : Assignment n) (v : Fin n)
    (hp : evalLiteral a (positivePivot v) = true)
    (hn : evalLiteral a (negativePivot v) = true) : False := by
  have hpos : a v = true := by
    simpa [evalLiteral, positivePivot] using hp
  have hneg : a v = false := by
    have h : !(a v) = true := by
      simpa [evalLiteral, negativePivot] using hn
    simpa using h
  cases hpos.symm.trans hneg

/-- If an assignment satisfies both parents, it satisfies their resolvent. -/
theorem resolveClause_sound {n : ℕ}
    (a : Assignment n) (left right : Clause n) (v : Fin n)
    (hleftPivot : positivePivot v ∈ left)
    (hrightPivot : negativePivot v ∈ right)
    (hleft : ClauseSatisfied a left)
    (hright : ClauseSatisfied a right) :
    ClauseSatisfied a (resolveClause left right v) := by
  rcases hleft with ⟨l, hl, hval⟩
  by_cases heq : l = positivePivot v
  · subst l
    rcases hright with ⟨r, hr, rval⟩
    by_cases hrEq : r = negativePivot v
    · subst r
      exact False.elim (opposite_literals_conflict a v hval rval)
    · refine ⟨r, List.mem_append.mpr (Or.inr ?_), rval⟩
      exact (mem_removeLiteral_iff _ _ _).2 ⟨hr, hrEq⟩
  · refine ⟨l, List.mem_append.mpr (Or.inl ?_), hval⟩
    exact (mem_removeLiteral_iff _ _ _).2 ⟨hl, heq⟩

/-- A resolution proof is a finite derivation from original input clauses. -/
inductive ResolutionProof {n : ℕ} (f : CNF n) : Clause n → Prop
  | input {c : Clause n} : c ∈ f → ResolutionProof f c
  | resolve {left right : Clause n} {v : Fin n} :
      ResolutionProof f left →
      ResolutionProof f right →
      positivePivot v ∈ left →
      negativePivot v ∈ right →
      ResolutionProof f (resolveClause left right v)

/-- Every clause derived by resolution is entailed by the original CNF. -/
theorem resolutionProof_sound {n : ℕ} (f : CNF n)
    {c : Clause n} (proof : ResolutionProof f c) :
    ∀ a : Assignment n, CNFSatisfied a f → ClauseSatisfied a c := by
  induction proof with
  | input hc =>
      intro a hsat
      exact hsat _ hc
  | @resolve left right v hleft hright hp hn ihLeft ihRight =>
      intro a hsat
      exact resolveClause_sound a left right v hp hn
        (ihLeft a hsat) (ihRight a hsat)

/-- An empty-clause resolution derivation is an UNSAT certificate. -/
def HasResolutionRefutation {n : ℕ} (f : CNF n) : Prop :=
  ResolutionProof f []

/-- Kernel-checked soundness of the UNSAT certificate format. -/
theorem resolution_refutation_proves_unsat {n : ℕ}
    (f : CNF n) (certificate : HasResolutionRefutation f) :
    ¬ IsSAT f := by
  intro hs
  rcases hs with ⟨a, ha⟩
  have hsat : CNFSatisfied a f := witness_checker_sound f a ha
  have hempty : ClauseSatisfied a [] :=
    resolutionProof_sound f certificate a hsat
  rcases hempty with ⟨l, hl, _⟩
  simp at hl

/-- A one-clause contradiction has a concrete one-step resolution refutation. -/
def unitContradictionRefutation {n : ℕ}
    (v : Fin n) (f : CNF n)
    (hpos : [positivePivot v] ∈ f)
    (hneg : [negativePivot v] ∈ f) :
    HasResolutionRefutation f := by
  change ResolutionProof f []
  simpa [resolveClause, removeLiteral, positivePivot, negativePivot] using
    (ResolutionProof.resolve
      (v := v)
      (left := [positivePivot v])
      (right := [negativePivot v])
      (ResolutionProof.input hpos)
      (ResolutionProof.input hneg)
      (by simp [positivePivot])
      (by simp [negativePivot]))

#print axioms opposite_literals_conflict
#print axioms resolveClause_sound
#print axioms resolutionProof_sound
#print axioms resolution_refutation_proves_unsat
#print axioms unitContradictionRefutation

end SAT
end Complexity
end M311
