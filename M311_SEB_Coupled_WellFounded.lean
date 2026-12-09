import M311_SAT_SEB_Coupling

/-!
# Well-foundedness of the actual SAT × SEB product transition

The SEB controller alone admits a stationary self-loop. That fact does NOT
invalidate progress of the coupled SAT population: the product transition
also requires a verifier-gated population update, and that update strictly
reduces the finite live population.

This module records the correct product-level rank. It does not claim a
polynomial bound: the initial population may contain 2^n assignments.
-/ 

namespace M311
namespace Complexity
namespace SAT

/-- The live verified-candidate population size is the product-system rank. -/
noncomputable def coupledPopulationRank {n : ℕ} {f : CNF n}
    (s : SEBCoupledState f) : ℕ :=
  s.population.remaining.card

/-- Every actual coupled transition strictly decreases the population rank. -/
theorem coupledPopulationRank_strictly_decreases
    {n : ℕ} {f : CNF n} {s t : SEBCoupledState f}
    (h : SEBCoupledStep s t) :
    coupledPopulationRank t < coupledPopulationRank s := by
  have hcard := seb_coupled_population_progress h
  simp only [coupledPopulationRank]
  omega

/-- The complete SAT-population × SEB product transition is well-founded. -/
theorem seb_coupled_step_wellFounded {n : ℕ} {f : CNF n} :
    WellFounded (fun next current : SEBCoupledState f =>
      SEBCoupledStep current next) := by
  apply Subrelation.wf
    (r := fun next current : SEBCoupledState f =>
      coupledPopulationRank next < coupledPopulationRank current)
  · intro next current h
    exact coupledPopulationRank_strictly_decreases h
  · exact InvImage.wf coupledPopulationRank Nat.lt_wfRel.wf

/-- No infinite sequence of legal coupled transitions exists. -/
theorem no_infinite_seb_coupled_run {n : ℕ} {f : CNF n} :
    WellFounded (fun next current : SEBCoupledState f =>
      SEBCoupledStep current next) :=
  seb_coupled_step_wellFounded

end SAT
end Complexity
end M311
