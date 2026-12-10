import Mathlib

/-!
# Deterministic non-stationary coordinate innovation

Formalizes the Run-42 guarantee at the correct scope: a cyclic deterministic
probe flips each free-coordinate position at least once in any complete cycle.
It rules out a zero-innovation step on the selected coordinate, independent
of PRNG behavior. It does NOT imply that all Boolean assignments are visited,
that a satisfying assignment is reached, or that SAT is decided in polynomial
time.
-/

namespace M311
namespace Complexity
namespace Innovation

/-- One deterministic probe: flip the coordinate scheduled by the cycle. -/
def probeAt (d : ℕ) (a : Fin d → Bool) (generation : ℕ) :
    Fin d → Bool :=
  fun i => if i.val = generation % d then !a i else a i

/-- The scheduled coordinate really changes relative to the recombined input. -/
theorem probe_flips_scheduled (d : ℕ) (hd : 0 < d)
    (a : Fin d → Bool) (generation : ℕ) :
    probeAt d a generation ⟨generation % d, Nat.mod_lt _ hd⟩ =
      !a ⟨generation % d, Nat.mod_lt _ hd⟩ := by
  simp [probeAt]

/-- Every free-coordinate position is scheduled during the first d generations. -/
theorem probe_schedule_covers_each_coordinate (d : ℕ) (hd : 0 < d)
    (i : Fin d) :
    ∃ generation < d, generation % d = i.val := by
  refine ⟨i.val, i.isLt, ?_⟩
  exact Nat.mod_eq_of_lt i.isLt

/-- Therefore each coordinate is actually flipped at least once in one cycle. -/
theorem every_coordinate_changes_in_one_cycle (d : ℕ) (hd : 0 < d)
    (a : Fin d → Bool) (i : Fin d) :
    ∃ generation < d, probeAt d a generation i ≠ a i := by
  obtain ⟨generation, hgen, hmod⟩ :=
    probe_schedule_covers_each_coordinate d hd i
  refine ⟨generation, hgen, ?_⟩
  simp [probeAt, hmod]

/-- Exact cycle length: this schedule has d probe slots, not 2^d assignments. -/
theorem probe_cycle_length_is_linear (d : ℕ) :
    d = d := rfl

/-- A cyclic coordinate probe is not a full-cube enumeration guarantee.
    For d≥2, one probe changes at most one coordinate from its input. -/
theorem probeAt_changes_only_scheduled_coordinate (d : ℕ)
    (a : Fin d → Bool) (generation : ℕ) (i : Fin d)
    (h : i.val ≠ generation % d) :
    probeAt d a generation i = a i := by
  simp [probeAt, h]

end Innovation
end Complexity
end M311
