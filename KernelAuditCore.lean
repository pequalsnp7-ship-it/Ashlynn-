import Mathlib.Data.Nat.Basic

namespace KernelAuditCore

abbrev Var (n : Nat) := Fin n
abbrev Assign (n : Nat) := Fin n → Bool
abbrev Lit (n : Nat) := Fin n × Bool
abbrev Clause (n : Nat) := List (Lit n)
abbrev CNF (n : Nat) := List (Clause n)

def evalLit {n : Nat} (a : Assign n) (l : Lit n) : Bool :=
  a l.1 == l.2

def clauseSat {n : Nat} (a : Assign n) (c : Clause n) : Bool :=
  c.any (evalLit a)

def violations {n : Nat} (F : CNF n) (a : Assign n) : Nat :=
  (F.filter (fun c => !clauseSat a c)).length

def isSat {n : Nat} (F : CNF n) : Prop :=
  ∃ a : Assign n, violations F a = 0

/-- 1. Readout soundness: zero violations witnesses satisfiability. -/
theorem readout_sound {n : Nat} (F : CNF n) (a : Assign n)
    (hzero : violations F a = 0) : isSat F :=
  ⟨a, hzero⟩

/-- 2. Exact telescoping bound on a nonnegative excess sequence.
    If every step t < K before hitting 0 drops by at least delta > 0,
    then excess t cannot remain positive for t ≥ K when excess 0 ≤ K * delta. -/
theorem step_budget_from_uniform_drop
    (excess : Nat → Nat) (delta K : Nat)
    (hdelta : 0 < delta)
    (hinit : excess 0 ≤ K * delta)
    (hstep : ∀ t, t < K → excess t > 0 →
      excess (t + 1) + delta ≤ excess t) :
    ∀ t, K ≤ t →
      excess K = 0 ∨ (∃ s, s < K ∧ excess s = 0) := by
  intro t _
  by_cases hK : excess K = 0
  · exact Or.inl hK
  · right
    by_contra hnone
    push_neg at hnone
    -- Now forall s < K, excess s != 0 is directly in context as hnone.
    have hbound : ∀ r, r ≤ K → excess r + r * delta ≤ excess 0 := by
      intro r hr
      induction r with
      | zero => simp
      | succ r ih =>
          have hrK : r < K := by omega
          have hpos : excess r > 0 := by
            have := hnone r hrK
            omega
          have hd := hstep r hrK hpos
          have hprev := ih
          have hmul : (r + 1) * delta = r * delta + delta := by
            simp [Nat.succ_mul]
          rw [hmul]
          omega
    have hfinal := hbound K (Nat.le_refl K)
    omega

/-- 3. Explicit open obligation record (NOT proved; kept separate from kernel lemmas). -/
structure GlobalEscapeObligation where
  n : Nat
  F : CNF n
  hsat : isSat F
  select : Assign n → Assign n
  strict_decrease : ∀ a : Assign n, violations F a > 0 →
    violations F (select a) < violations F a

end KernelAuditCore
