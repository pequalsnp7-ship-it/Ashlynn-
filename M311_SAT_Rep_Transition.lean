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
    simp [Nat.add_comm] using (List.take_add_one φ k hk)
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

/-- The transition never changes the original formula. -/
theorem repStep_source {n : ℕ} (r : Rep n) :
    (repStep r).source = r.source := by
  by_cases h : r.processed < r.source.length <;> simp [repStep, h]

/-- Repeated transitions preserve the original source formula. -/
theorem repRun_source {n : ℕ} (k : ℕ) (r : Rep n) :
    (repRun k r).source = r.source := by
  induction k generalizing r with
  | zero => rfl
  | succ k ih =>
      simp only [repRun]
      rw [ih, repStep_source]

/-- Exact filtering is preserved through every finite run. -/
theorem repRun_preserves_exactness {n : ℕ} (k : ℕ) (r : Rep n)
    (hExact : ExactFilter r) :
    ExactFilter (repRun k r) := by
  induction k generalizing r with
  | zero => simpa [repRun] using hExact
  | succ k ih =>
      simpa [repRun] using
        ih (repStep r) (repStep_preserves_exactness r hExact)

/-- A complete run from the empty constraint denotes exactly the satisfying assignments. -/
theorem initialRep_run_exact {n : ℕ} (φ : CNF n) :
    ∀ a, a ∈ decode (repRun φ.length (initialRep φ)) ↔
      evalCNF a φ = true := by
  let rfinal := repRun φ.length (initialRep φ)
  have hExact : ExactFilter rfinal := by
    exact repRun_preserves_exactness φ.length (initialRep φ) (initialRep_exact φ)
  have hsource : rfinal.source = φ := by
    dsimp [rfinal]
    exact repRun_source φ.length (initialRep φ)
  have hterminal : rfinal.processed = rfinal.source.length := by
    have h := repRun_reaches_terminal (initialRep φ)
    simpa [rfinal, initialRep] using h
  simpa [hsource] using decode_complete rfinal hExact hterminal

/-- A structural size measure for a stored clause constraint. -/
def constraintNodeCount {n : ℕ} (s : SymConstraint n) : ℕ :=
  s.foldl (fun count clause => count + clause.length + 1) 0

/-- Bit length of a literal's variable index, polarity, and fixed encoding overhead. -/
def literalBitSize {n : ℕ} (l : Literal n) : ℕ :=
  Nat.log2 (l.varIndex.val + 1) + 2

/-- Encoded bit size of a symbolic clause constraint. -/
def constraintBitSize {n : ℕ} (s : SymConstraint n) : ℕ :=
  s.foldl (fun total clause =>
    total + 1 + clause.foldl (fun bits lit => bits + literalBitSize lit) 0) 0

/-- Encoded source size, including clause boundaries and fixed state overhead. -/
def formulaBitSize {n : ℕ} (φ : CNF n) : ℕ :=
  constraintBitSize φ + φ.length + 2

/--
Conservative list-representation bit-cost model for one update. A guarded list
lookup may scan the source; this charges the full encoded source size rather
than pretending indexed access is constant-time. The original source remains
shared, and the update conses one clause reference and updates the cursor.
-/
def repStepBitCost {n : ℕ} (r : Rep n) : ℕ :=
  formulaBitSize r.source

/-- Total representation-transition cost for k updates in the same model. -/
def repRunBitCost {n : ℕ} : ℕ → Rep n → ℕ
  | 0, _ => 0
  | k + 1, r => repStepBitCost r + repRunBitCost k (repStep r)

/-- Each update has the same source-size upper charge. -/
theorem repRunBitCost_exact {n : ℕ} (k : ℕ) (r : Rep n) :
    repRunBitCost k r = k * formulaBitSize r.source := by
  induction k generalizing r with
  | zero => simp [repRunBitCost]
  | succ k ih =>
      calc
        repRunBitCost (k + 1) r
            = repStepBitCost r + repRunBitCost k (repStep r) := rfl
        _ = formulaBitSize r.source +
              k * formulaBitSize (repStep r).source := by
                rw [repStepBitCost, ih]
        _ = formulaBitSize r.source +
              k * formulaBitSize r.source := by rw [repStep_source]
        _ = (k + 1) * formulaBitSize r.source := by ring

/-- The full clause-processing run has a quadratic upper bound in input bits. -/
theorem initialRep_run_bitCost_quadratic {n : ℕ} (φ : CNF n) :
    repRunBitCost φ.length (initialRep φ) ≤ formulaBitSize φ ^ 2 := by
  rw [repRunBitCost_exact]
  have hlen : φ.length ≤ formulaBitSize φ := by
    simp [formulaBitSize]
    omega
  simpa [initialRep, formulaBitSize] using
    Nat.mul_le_mul_right (formulaBitSize φ) hlen

/-- Decoder membership bit-cost hook, parameterized by stored encoding size. -/
def decodeMembershipBitCost {n : ℕ} (r : Rep n) : ℕ :=
  constraintBitSize r.constraint

/-- No runtime emptiness-query implementation exists in this baseline. -/
def emptinessQueryBitCost {n : ℕ} (_r : Rep n) : Option ℕ := none

/-- No runtime witness-extraction implementation exists in this baseline. -/
def witnessQueryBitCost {n : ℕ} (_r : Rep n) : Option ℕ := none

end SAT
end Complexity
end M311
