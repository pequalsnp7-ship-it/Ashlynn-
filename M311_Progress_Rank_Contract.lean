import Mathlib

/-!
# M-311 progress-rank contract

This module isolates the exact mathematical condition needed to turn
population evolution into a termination proof. It deliberately does not
invent a formula-derived rank or claim that the present SEB transitions
satisfy this condition.

A future concrete NSIS proof must instantiate rank using only
problem-derived, non-target-leaking information, then prove that every
nonterminal concrete transition strictly decreases it and that its initial
value is polynomially bounded in the encoded input length.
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
  have hacc : ∀ n, ∀ x, rank x = n → Acc (rankRelation rank) x := by
    intro n
    induction n using Nat.strong_induction_on with
    | h n ih =>
      intro x hx
      apply Acc.intro
      intro y hy
      exact ih (rank y) (by simpa [rankRelation, hx] using hy) y rfl
  exact InvImage.wf rank Nat.lt_wfRel.wf

/--
The required progress obligation: each actual nonterminal transition
strictly decreases the same rank. Here step current next is the
forward transition relation.
-/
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

/--
The rank-based route to a polynomial iteration bound has three explicit
premises:
1. every nonterminal transition strictly decreases the rank;
2. the initial rank is bounded by a polynomial in input length;
3. each transition's bit cost is polynomially bounded.

No current M-311 theorem establishes these premises for the actual
population/SEB transition system.
-/
structure PolynomialProgressCertificate (State : Type) where
  rank : Rank State
  step : State → State → Prop
  progress : StrictProgress rank step
  initialRankBound : ℕ → ℕ
  polynomialInitialRank : Prop
  polynomialStepBitCost : Prop

end Progress
end Complexity
end M311
