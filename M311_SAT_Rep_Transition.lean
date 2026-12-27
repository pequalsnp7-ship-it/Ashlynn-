import M311_SAT_Witness_Verifier

/-!
# Compact symbolic SAT population: clause-by-clause transition

The carrier stores a CNF constraint, never a list of assignments.  The
independent witness checker remains in M311_SAT_Witness_Verifier.

The decoder is a specification map.  No runtime emptiness or witness query is
implemented here, and no polynomial SAT decision claim is made.
-/

namespace M311
namespace Complexity
namespace SAT

/-- A symbolic constraint is a conjunction of clauses. -/
abbrev SymConstraint (n : ℕ) := CNF n

/-- Boolean evaluation of a symbolic constraint. -/
def evalConstraint {n : ℕ} (a : Assignment n) (s : SymConstraint n) : Bool :=
  evalCNF a s

/-- The first k clauses of a formula, interpreted propositionally. -/
def satisfiesPrefix {n : ℕ} (φ : CNF n) (k : ℕ) (a : Assignment n) : Prop :=
  evalCNF a (φ.take k) = true

/-- The compact authoritative state.  Only this object is changed by repStep. -/
structure Rep (n : ℕ) where
  source : CNF n
  constraint : SymConstraint n
  processed : ℕ
  bound : processed ≤ source.length

/-- Proof-only decoder: the assignments represented by the symbolic constraint. -/
def decode {n : ℕ} (r : Rep n) : Set (Assignment n) :=
  {a | evalConstraint a r.constraint = true}

/-- The represented constraint is exactly the processed source prefix. -/
def ExactFilter {n : ℕ} (r : Rep n) : Prop :=
  ∀ a, a ∈ decode r ↔ satisfiesPrefix r.source r.processed a

/-- Guarded lookup of the clause at index k. -/
def getClauseAt? {n : ℕ} (φ : CNF n) (k : ℕ) : Option (Clause n) :=
  φ[k]?

/-- Initial symbolic population: the empty conjunction denotes every assignment. -/
def initialRep {n : ℕ} (φ : CNF n) : Rep n where
  source := φ
  constraint := []
  processed := 0
  bound := Nat.zero_le _

/-- Incorporate the next source clause by conjoining it into the symbolic state. -/
def repStep {n : ℕ} (r : Rep n) : Rep n :=
  if h : r.processed < r.source.length then
    let c := r.source[r.processed]
    { source := r.source
      constraint := c :: r.constraint
      processed := r.processed + 1
      bound := Nat.succ_le_of_lt h }
  else
    r

/-- Appending one clause to a prefix gives the next prefix. -/
private theorem satisfiesPrefix_step {n : ℕ}
    (φ : CNF n) {k : ℕ} (hk : k < φ.length) (a : Assignment n) :
    satisfiesPrefix φ (k + 1) a ↔
      satisfiesPrefix φ k a ∧ evalClause a φ[k] = true := by
  unfold satisfiesPrefix evalCNF
  have htake : φ.take (k + 1) = φ.take k ++ [φ[k]] := by
    simpa [Nat.add_comm] using (List.take_add_one φ k hk)
  rw [htake]
  simp only [List.all_eq_true]
  constructor
  · intro h
    constructor
    · intro x hx
      exact h x (List.mem_append.mpr (Or.inl hx))
    · exact h _ (List.mem_append.mpr (Or.inr (by simp)))
  · rintro ⟨hprefix, hclause⟩ x hx
    rcases List.mem_append.mp hx with hx | hx
    · exact hprefix x hx
    · have hxEq : x = φ[k] := List.mem_singleton.mp hx
      simpa [hxEq] using hclause

/-- The initial representation satisfies the exact-prefix invariant. -/
theorem initialRep_exact {n : ℕ} (φ : CNF n) :
    ExactFilter (initialRep φ) := by
  intro a
  simp [ExactFilter, decode, initialRep, evalConstraint, satisfiesPrefix, evalCNF]

/-- One clause update preserves exact symbolic population semantics. -/
theorem repStep_preserves_exactness {n : ℕ}
    (r : Rep n) (hExact : ExactFilter r) :
    ExactFilter (repStep r) := by
  intro a
  dsimp [repStep]
  split_ifs with hlt
  · change
      (evalClause a r.source[r.processed] && evalCNF a r.constraint) = true ↔
        satisfiesPrefix r.source (r.processed + 1) a
    rw [Bool.and_eq_true]
    have hprev : evalCNF a r.constraint = true ↔
        satisfiesPrefix r.source r.processed a := by
      simpa [decode, evalConstraint] using hExact a
    rw [hprev]
    simpa [and_comm] using (satisfiesPrefix_step r.source hlt a).symm
  · exact hExact a

/-- Every active transition advances the processed-clause cursor by one. -/
theorem repStep_progress {n : ℕ} (r : Rep n)
    (h : r.processed < r.source.length) :
    (repStep r).processed = r.processed + 1 := by
  simp [repStep, h]

/-- Repeatedly apply the concrete one-clause transition. -/
def repRun {n : ℕ} : ℕ → Rep n → Rep n
  | 0, r => r
  | k + 1, r => repRun k (repStep r)

/-- The remaining-clause rank strictly decreases on every active step. -/
theorem repStep_remaining_decreases {n : ℕ} (r : Rep n)
    (h : r.processed < r.source.length) :
    r.source.length - (repStep r).processed < r.source.length - r.processed := by
  rw [repStep_progress r h]
  omega

/-- Exactly the remaining-clause count of steps reaches the terminal cursor. -/
theorem repRun_reaches_terminal {n : ℕ} (r : Rep n) :
    (repRun (r.source.length - r.processed) r).processed = r.source.length := by
  generalize hd : r.source.length - r.processed = d
  induction d generalizing r with
  | zero =>
      have hbound := r.bound
      have hp : r.processed = r.source.length := by omega
      simp [repRun, hp]
  | succ d ih =>
      have hpositive : 0 < r.source.length - r.processed := by
        rw [hd]
        omega
      have hlt : r.processed < r.source.length :=
        (Nat.sub_pos_iff_lt).mp hpositive
      have hsource : (repStep r).source = r.source := by
        simp [repStep, hlt]
      have hnext : (repStep r).source.length - (repStep r).processed = d := by
        rw [hsource, repStep_progress r hlt]
        omega
      simpa [repRun, hsource, hd] using ih (repStep r) hnext

/-- At the terminal cursor, exact filtering is full-CNF satisfaction. -/
theorem decode_complete {n : ℕ} (r : Rep n)
    (hExact : ExactFilter r) (h : r.processed = r.source.length) :
    ∀ a, a ∈ decode r ↔ evalCNF a r.source = true := by
  intro a
  calc
    a ∈ decode r ↔ satisfiesPrefix r.source r.processed a := hExact a
    _ ↔ evalCNF a r.source = true := by
      simp [satisfiesPrefix, h]

/-- A structural size measure for the stored clause constraint. -/
def constraintNodeCount {n : ℕ} (s : SymConstraint n) : ℕ :=
  s.foldl (fun count clause => count + clause.length + 1) 0

/--
Abstract bit-cost hook for the state update: one persistent-list cons plus
incrementing the binary cursor.  This is a representation-level cost model,
not a measured Lean runtime benchmark.
-/
def repStepBitCost {n : ℕ} (r : Rep n) : ℕ :=
  Nat.log2 (r.processed + 1) + 2

/-- Bit length of a literal's variable index, polarity, and fixed encoding overhead. -/
def literalBitSize {n : ℕ} (l : Literal n) : ℕ :=
  Nat.log2 (l.varIndex.val + 1) + 2

/-- Encoded bit size of the symbolic clause constraint. -/
def constraintBitSize {n : ℕ} (s : SymConstraint n) : ℕ :=
  s.foldl (fun total clause =>
    total + 1 + clause.foldl (fun bits lit => bits + literalBitSize lit) 0) 0

/-- Decoder membership bit-cost hook, parameterized by the stored encoding size. -/
def decodeMembershipBitCost {n : ℕ} (r : Rep n) : ℕ :=
  constraintBitSize r.constraint

/-- No runtime emptiness-query implementation exists in this baseline. -/
def emptinessQueryBitCost {n : ℕ} (_r : Rep n) : Option ℕ := none

/-- No runtime witness-extraction implementation exists in this baseline. -/
def witnessQueryBitCost {n : ℕ} (_r : Rep n) : Option ℕ := none

end SAT
end Complexity
end M311
