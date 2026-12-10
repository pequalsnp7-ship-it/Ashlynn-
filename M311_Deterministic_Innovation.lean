import Mathlib

/-!
# Deterministic non-stationary coordinate innovation

A deterministic schedule covers the coordinates not fixed by propagation.
For each scheduled free coordinate, the probe flips the recombined child bit.
The schedule coverage premise is explicit: the theorem does not pretend that
an arbitrary schedule covers the free coordinates.

This formalizes coordinate innovation and retention, not universal SAT
reachability. Visiting every Boolean assignment still requires an additional
mechanism; the simple full-cube construction takes 2^n candidates.
-/

namespace M311
namespace Complexity
namespace Innovation

/-- A schedule of k probe slots over d Boolean coordinates. -/
abbrev Schedule (d k : ℕ) := Fin k → Fin d

/-- Probe one scheduled coordinate, while respecting unit-propagated values. -/
def probeAt {d k : ℕ} (schedule : Schedule d k)
    (fixed : Fin d → Option Bool) (a : Fin d → Bool)
    (generation : ℕ) (hk : 0 < k) : Fin d → Bool :=
  let selected := schedule ⟨generation % k, Nat.mod_lt _ hk⟩
  fun i =>
    match fixed i with
    | some value => value
    | none => if i = selected then !a i else a i

/-- The scheduled free coordinate is changed exactly, independent of PRNG. -/
theorem probe_flips_scheduled_free {d k : ℕ}
    (schedule : Schedule d k) (fixed : Fin d → Option Bool)
    (a : Fin d → Bool) (slot : Fin k) (hk : 0 < k)
    (hfree : fixed (schedule slot) = none) :
    probeAt schedule fixed a slot.val hk (schedule slot) =
      !a (schedule slot) := by
  have hmod : slot.val % k = slot.val := Nat.mod_eq_of_lt slot.isLt
  simp [probeAt, hmod, hfree]

/-- Every free coordinate is scheduled if the schedule covers all free indices. -/
theorem every_free_coordinate_is_scheduled {d k : ℕ}
    (schedule : Schedule d k) (fixed : Fin d → Option Bool)
    (hcoverage : ∀ i, fixed i = none → ∃ slot : Fin k, schedule slot = i)
    (i : Fin d) (hfree : fixed i = none) :
    ∃ slot : Fin k, schedule slot = i :=
  hcoverage i hfree

/-- Under coverage, every free coordinate changes in at least one probe slot. -/
theorem every_free_coordinate_changes {d k : ℕ}
    (schedule : Schedule d k) (fixed : Fin d → Option Bool)
    (a : Fin d → Bool) (hk : 0 < k)
    (hcoverage : ∀ i, fixed i = none → ∃ slot : Fin k, schedule slot = i)
    (i : Fin d) (hfree : fixed i = none) :
    ∃ slot : Fin k,
      probeAt schedule fixed a slot.val hk i ≠ a i := by
  obtain ⟨slot, hslot⟩ := hcoverage i hfree
  refine ⟨slot, ?_⟩
  have hflip := probe_flips_scheduled_free schedule fixed a slot hk (by
    simpa [hslot] using hfree)
  have hflip' : probeAt schedule fixed a slot.val hk i = !a i := by
    simpa [hslot] using hflip
  rw [hflip']
  cases a i <;> decide

/-- The probe is retained as the first member of the next population. -/
def retainProbe {d : ℕ} (population : List (Fin d → Bool))
    (probe : Fin d → Bool) : List (Fin d → Bool) :=
  probe :: population

theorem retained_probe_is_member {d : ℕ}
    (population : List (Fin d → Bool)) (probe : Fin d → Bool) :
    probe ∈ retainProbe population probe := by
  simp [retainProbe]

/-- The schedule makes a nonzero Boolean change on its selected free bit. -/
theorem selected_probe_is_nonstationary {d k : ℕ}
    (schedule : Schedule d k) (fixed : Fin d → Option Bool)
    (a : Fin d → Bool) (slot : Fin k) (hk : 0 < k)
    (hfree : fixed (schedule slot) = none) :
    probeAt schedule fixed a slot.val hk (schedule slot) ≠
      a (schedule slot) := by
  rw [probe_flips_scheduled_free schedule fixed a slot hk hfree]
  cases a (schedule slot) <;> decide

/-- This theorem is intentionally only a one-coordinate innovation guarantee:
    it does not claim that a satisfying assignment is reached. -/
theorem probe_does_not_change_unscheduled_free_bit {d k : ℕ}
    (schedule : Schedule d k) (fixed : Fin d → Option Bool)
    (a : Fin d → Bool) (generation : ℕ) (hk : 0 < k)
    (i : Fin d) (hfree : fixed i = none)
    (hnotSelected :
      i ≠ schedule ⟨generation % k, Nat.mod_lt _ hk⟩) :
    probeAt schedule fixed a generation hk i = a i := by
  simp [probeAt, hfree, hnotSelected]

end Innovation
end Complexity
end M311
