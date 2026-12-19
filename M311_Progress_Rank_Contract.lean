import Mathlib

/-
# M-311 progress-rank contract

This module states the mathematical implication from a genuinely
strictly-descending natural-valued rank to a finite iteration bound.
It does not assert that the current population/SEB transition relation
satisfies strict progress, nor that the initial rank is polynomially bounded.
-/

namespace M311
namespace Complexity
namespace Progress

abbrev Rank (State : Type) := State → ℕ

def rankRelation {State : Type} (rank : Rank State) :
    State → State → Prop :=
  fun next current => rank next < rank current

theorem rank_relation_wellFounded {State : Type}
    (rank : Rank State) :
    WellFounded (rankRelation rank) := by
  exact InvImage.wf rank Nat.lt_wfRel.wf

def StrictProgress {State : Type}
    (rank : Rank State) (step : State → State → Prop) : Prop :=
  ∀ ⦃current next⦄, step current next → rank next < rank current

theorem strict_progress_excludes_self_loop {State : Type}
    (rank : Rank State) (step : State → State → Prop)
    (hprogress : StrictProgress rank step) :
    ∀ s, ¬ step s s := by
  intro s hstep
  exact Nat.lt_irrefl _ (hprogress hstep)

/-- Each adjacent element of the list is strictly smaller than its predecessor. -/
def StrictlyDescending : List ℕ → Prop
  | [] => True
  | [_] => True
  | x :: y :: rest => y < x ∧ StrictlyDescending (y :: rest)

/--
A strictly descending list of naturals has at most one more element
than its first element. This is a list-level arithmetic lemma only;
the application must separately prove strict descent for every actual
algorithm transition.
-/
theorem descending_nat_chain_bound (xs : List ℕ)
    (h : StrictlyDescending xs) :
    xs.length ≤ xs.head?.getD 0 + 1 := by
  induction xs with
  | nil =>
      simp
  | cons x tail ih =>
      cases tail with
      | nil =>
          simp
      | cons y ys =>
          simp only [StrictlyDescending] at h
          have htail : (y :: ys).length ≤ y + 1 := ih h.2
          simp at htail ⊢
          omega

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
