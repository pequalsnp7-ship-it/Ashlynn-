import Mathlib

/-!
# M-311 progress-rank contract

This module isolates the exact mathematical conditions needed to derive a
polynomial running-time theorem from population evolution. It does not invent
a formula-derived rank or claim that the present SEB transitions satisfy the
conditions.

A future concrete NSIS proof must instantiate the rank using only
problem-derived, non-target-leaking information, prove strict decrease for
every actual nonterminal transition, and provide explicit polynomial bounds
for both the initial rank and per-transition bit cost.
-/

namespace M311
namespace Complexity
namespace Progress

/-- A proposed natural-number progress rank for concrete algorithm states. -/
abbrev Rank (State : Type) := State → ℕ

/-- The well-founded relation induced by strict decrease of a rank. -/
def rankRelation {State : Type} (rank : Rank State) :
    State → State → Prop :=
  fun next current => rank next < rank current

/-- Every natural-valued rank induces a well-founded descent relation. -/
theorem rank_relation_wellFounded {State : Type}
    (rank : Rank State) :
    WellFounded (rankRelation rank) := by
  exact InvImage.wf rank Nat.lt_wf

/-- The actual forward transition must strictly decrease the same rank. -/
def StrictProgress {State : Type}
    (rank : Rank State) (step : State → State → Prop) : Prop :=
  ∀ ⦃current next⦄, step current next → rank next < rank current

/-- A strict-progress transition cannot contain a stationary self-loop. -/
theorem strict_progress_excludes_self_loop {State : Type}
    (rank : Rank State) (step : State → State → Prop)
    (hprogress : StrictProgress rank step) :
    ∀ s, ¬ step s s := by
  intro s hstep
  exact Nat.lt_irrefl _ (hprogress hstep)

/-- A numeric function is polynomially bounded when fixed c,k work for all n. -/
def PolynomiallyBounded (f : ℕ → ℕ) : Prop :=
  ∃ c k, ∀ n, f n ≤ c * (n + 1) ^ k

/-- A run whose natural-number rank strictly decreases has at most its
initial rank many transitions. -/
theorem descending_nat_chain_bound :
    ∀ (B : ℕ) (xs : List ℕ),
      xs.head? = some B →
      (∀ i, i + 1 < xs.length → xs[i + 1] < xs[i]) →
      xs.length ≤ B + 1 := by
  intro B xs hhead hdec
  induction xs generalizing B with
  | nil =>
      simp at hhead
  | cons x tail ih =>
      simp at hhead
      subst x
      cases tail with
      | nil => simp
      | cons y ys =>
          have htailBound : (y :: ys).length ≤ y + 1 := by
            apply ih y
            · rfl
            · intro i hi
              exact hdec (i + 1) (by simpa using hi)
          have hfirst : y < B := by
            have := hdec 0 (by simp)
            simpa using this
          simp at htailBound ⊢
          omega

/--
An evidence-bearing certificate interface for a concrete implementation.
Every polynomial bound is accompanied by a proof. The initial-rank bound
applies to the actual initial state; the step-cost bound applies to every
transition of the actual step relation. A concrete M-311 instance must
supply all fields.
-/
structure PolynomialProgressCertificate (State : Type) where
  rank : Rank State
  step : State → State → Prop
  progress : StrictProgress rank step
  initial : State
  inputSize : State → ℕ
  initialRankBound : ℕ → ℕ
  initialRankPolynomial : PolynomiallyBounded initialRankBound
  initialRankBound_sound :
    rank initial ≤ initialRankBound (inputSize initial)
  stepBitCost : State → State → ℕ
  stepBitCostBound : ℕ → ℕ
  stepBitCostPolynomial : PolynomiallyBounded stepBitCostBound
  stepBitCostBound_sound :
    ∀ ⦃a b⦄, step a b →
      stepBitCost a b ≤ stepBitCostBound (inputSize a)

end Progress
end Complexity
end M311
