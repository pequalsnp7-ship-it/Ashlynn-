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
  intro x
  exact hacc (rank x) x rfl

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
If the initial rank is at most B, every strictly descending run has at
most B transitions. This is the numerical part of a termination bound;
the application must still prove B is polynomial in input length.
-/
theorem descending_nat_chain_bound :
    ∀ (B : ℕ) (xs : List ℕ),
      xs.head? = some B →
      (∀ i, i + 1 < xs.length →
        xs[i + 1]'(by omega) < xs[i]'(by omega)) →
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
              have htail : i + 1 < (y :: ys).length := by
                simpa using hi
              have hidx : i + 1 + 1 < (B :: y :: ys).length := by
                simp only [List.length_cons]
                omega
              exact hdec (i + 1) hidx
          have hfirst : y < B := by
            have hidx : 0 + 1 < (B :: y :: ys).length := by simp
            have := hdec 0 hidx
            simpa using this
          simp at htailBound ⊢
          omega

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
