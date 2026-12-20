import Mathlib

/-!
Ashlynn NSIS / M-311
Darwinian fitness: exact theorem boundary.

This module proves the mathematical consequence of elite retention:
best-so-far fitness is monotone. It also proves that elite retention alone
cannot force convergence: a transition that continually supplies no
improvement is a fixed point, even when a larger target fitness exists.

This is deliberately a contract/countermodel, not a claim that the current
Python Darwinian transition has a SAT-progress theorem. The SAT objective
must be connected to the actual M-311 variation rule before such a theorem
can be stated honestly.
-/

namespace M311.DarwinianFitness

/-- Best-so-far fitness after retaining the incumbent elite. -/
def nextBest (best offspring : Nat) : Nat := max best offspring

/-- Elite retention makes best-so-far fitness non-decreasing. -/
theorem nextBest_ge_best (best offspring : Nat) :
    best ≤ nextBest best offspring := by
  exact Nat.le_max_left best offspring

/-- If no offspring improves the incumbent, the best-so-far value is fixed. -/
theorem nextBest_eq_best_of_no_improvement
    (best offspring : Nat) (h : offspring ≤ best) :
    nextBest best offspring = best := by
  exact Nat.max_eq_left h

/-- Repeated Darwinian generations, with the incumbent elite retained. -/
def runBest : Nat → Nat → (Nat → Nat) → Nat
  | 0, best, _ => best
  | n + 1, best, offspring =>
      runBest n (nextBest best (offspring best)) offspring

/-- The best-so-far fitness never decreases over any finite number of generations. -/
theorem runBest_ge (n : Nat) (best : Nat) (offspring : Nat → Nat) :
    best ≤ runBest n best offspring := by
  induction n generalizing best with
  | zero =>
      simp [runBest]
  | succ n ih =>
      simp only [runBest]
      exact le_trans (nextBest_ge_best best (offspring best))
        (ih (nextBest best (offspring best)))

/-- A population transition that never produces a strict improvement
    remains at its incumbent fitness forever. -/
theorem runBest_fixed_of_no_improvement
    (n best : Nat) (offspring : Nat → Nat)
    (h : ∀ current, offspring current ≤ best) :
    runBest n best offspring = best := by
  induction n generalizing best with
  | zero =>
      rfl
  | succ n ih =>
      simp only [runBest]
      rw [nextBest_eq_best_of_no_improvement best (offspring best) (h best)]
      exact ih best h

/-- Elitism alone does not imply reaching a larger target fitness:
    for every finite horizon there is a strictly larger target while a
    non-improving transition stays fixed at the incumbent. -/
theorem elitism_alone_does_not_force_target
    (n best : Nat) :
    ∃ target : Nat, best < target ∧
      runBest n best (fun _ => best) = best := by
  refine ⟨best + 1, Nat.lt_succ_self best, ?_⟩
  exact runBest_fixed_of_no_improvement n best (fun _ => best)
    (by intro current; exact Nat.le_refl best)

/-- A strict-progress theorem needs an additional premise about the actual
    transition. This local lemma records the required one-step condition. -/
theorem strict_progress_step
    (best offspring : Nat) (h : best < offspring) :
    best < nextBest best offspring := by
  exact lt_of_lt_of_le h (Nat.le_max_right best offspring)

end M311.DarwinianFitness
