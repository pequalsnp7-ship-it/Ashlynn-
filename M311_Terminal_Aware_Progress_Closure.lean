import Mathlib

/-!
# M-311 terminal-aware progress closure contract

This module fixes an important logical issue in a global strict-decrease
contract: terminal states are allowed to remain stationary. Strict rank
decrease is required only when the source state is nonterminal.

This is a reusable proof interface, not a claim that the current SEB
relation or the unrecovered Newton Rotor recurrence satisfies it. The
actual M-311 transition implementation must discharge the progress premise.
-/

namespace M311
namespace Complexity
namespace TerminalProgress

/-- A transition must lower the rank only when it leaves a nonterminal state. -/
def ProgressBeforeTerminal {State : Type}
    (terminal : State → Prop)
    (step : State → State → Prop)
    (rank : State → ℕ) : Prop :=
  ∀ ⦃current next⦄, ¬ terminal current → step current next →
    rank next < rank current

/--
A path of n transitions whose source states are all nonterminal.
The final state may be terminal; no progress is demanded after arrival.
-/
inductive NonterminalPath {State : Type}
    (terminal : State → Prop)
    (step : State → State → Prop) :
    State → ℕ → State → Prop where
  | done (state : State) :
      NonterminalPath terminal step state 0 state
  | next {current middle finish : State} {n : ℕ}
      (h_nonterminal : ¬ terminal current)
      (h_step : step current middle)
      (tail : NonterminalPath terminal step middle n finish) :
      NonterminalPath terminal step current (n + 1) finish

/--
The number of nonterminal transitions is bounded by the initial natural
rank, provided the real transition relation proves progress before terminal.
This theorem is purely deductive; it does not supply the M-311 progress proof.
-/
theorem path_length_le_initial_rank {State : Type}
    (terminal : State → Prop)
    (step : State → State → Prop)
    (rank : State → ℕ)
    (hprogress : ProgressBeforeTerminal terminal step rank)
    {start finish : State} {n : ℕ}
    (path : NonterminalPath terminal step start n finish) :
    n ≤ rank start := by
  induction path with
  | done state =>
      simp
  | @next current middle finish n h_nonterminal h_step tail ih =>
      have hdecrease : rank middle < rank current :=
        hprogress h_nonterminal h_step
      omega

/-- Multiplying a transition-count bound by a uniform per-step cost bound. -/
theorem total_cost_le_product
    {steps rankBound perStepCost costBound : ℕ}
    (hsteps : steps ≤ rankBound)
    (hcost : perStepCost ≤ costBound) :
    steps * perStepCost ≤ rankBound * costBound := by
  exact Nat.mul_le_mul hsteps hcost

/--
Closure interface for a polynomial-time argument: the application must
instantiate rankBound and costBound with explicit polynomials in the input
length, then prove both bounds for the actual M-311 implementation.
-/
structure RuntimeBounds where
  rankBound : ℕ → ℕ
  stepBitCost : ℕ → ℕ
  rankPolynomial : Prop
  stepCostPolynomial : Prop

end TerminalProgress
end Complexity
end M311
