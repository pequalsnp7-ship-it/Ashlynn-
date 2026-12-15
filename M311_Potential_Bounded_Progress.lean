import M311_Coupled_Population_Dynamics

/-!
# Finite potential progress: exact scope

A natural-valued potential with strict decrease at every non-fixed state
forces a fixed point within at most the initial potential many transitions.
This is a finite-termination theorem only; it does not imply that the fixed
point is a SAT witness, nor that the potential is polynomially bounded in
input bit length.
-/

namespace M311
namespace Complexity
namespace SAT
namespace PotentialBound

/-- A sequence cannot strictly decrease in Nat for more than its initial
value plus one steps. -/
theorem strict_nat_descent_bounded (f : Nat → Nat) (p : Nat)
    (hp : f 0 = p)
    (hstrict : ∀ t, t ≤ p → f (t + 1) < f t) : False := by
  have hbound : ∀ t, t ≤ p + 1 → f t + t ≤ f 0 := by
    intro t
    induction t with
    | zero =>
        intro _
        simp
    | succ t ih =>
        intro ht
        have ht' : t ≤ p + 1 := by omega
        have hprev := ih ht'
        have hdrop : f (t + 1) < f t := hstrict t (by omega)
        omega
  have hlast := hbound (p + 1) (by omega)
  omega

/-- Orbit of a deterministic transition, indexed from zero. -/
def orbit {α : Type} (step : α → α) (x : α) : Nat → α
  | 0 => x
  | t + 1 => step (orbit step x t)

/-- Generic bounded fixed-point theorem. If every non-fixed state strictly
lowers a Nat potential, a fixed point is reached within potential x steps. -/
theorem reaches_fixed_point_bounded
    {α : Type} (step : α → α) (potential : α → Nat) (x : α)
    (hdrop : ∀ y, step y ≠ y → potential (step y) < potential y) :
    ∃ t, t ≤ potential x ∧ step (orbit step x t) = orbit step x t := by
  let p := potential x
  by_contra h
  have hnot : ∀ t, t ≤ p → step (orbit step x t) ≠ orbit step x t := by
    intro t ht heq
    apply h
    exact ⟨t, ht, heq⟩
  have hstrict : ∀ t, t ≤ p →
      potential (orbit step x (t + 1)) < potential (orbit step x t) := by
    intro t ht
    have hn := hnot t ht
    exact hdrop (orbit step x t) hn
  have hfalse := strict_nat_descent_bounded
    (fun t => potential (orbit step x t)) p rfl hstrict
  exact hfalse

/-- The exact M-311 one-bit controller reaches a fixed point within its
initial integer Information-Lagrangian value. Fixed point may have positive
Boolean energy; the separate reachability audit exhibits such a SAT trap. -/
theorem exact_controller_reaches_fixed_point_bounded
    {n K : Nat} (X : CoupledPopulation.Population n K) (f : CNF n) :
    ∃ t, t ≤ CoupledPopulation.informationLagrangian X f ∧
      CoupledPopulation.exactCoupledStep
          (orbit (fun Y => CoupledPopulation.exactCoupledStep Y f) X t) f =
        orbit (fun Y => CoupledPopulation.exactCoupledStep Y f) X t := by
  apply reaches_fixed_point_bounded
    (fun Y => CoupledPopulation.exactCoupledStep Y f)
    (fun Y => CoupledPopulation.informationLagrangian Y f) X
  intro Y hne
  unfold CoupledPopulation.exactCoupledStep at hne ⊢
  cases hm : CoupledPopulation.exactAdmissibleMoves Y f with
  | nil =>
      simp [hm] at hne
  | cons q qs =>
      rcases q with ⟨r, i⟩
      simpa [CoupledPopulation.exactCoupledStep, hm] using
        (CoupledPopulation.exactCoupledStep_decreases Y f (by simp [hm]))

end PotentialBound
end SAT
end Complexity
end M311
