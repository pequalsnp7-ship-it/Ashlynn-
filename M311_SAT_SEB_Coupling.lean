import M311_Formula_Coupled_Population
import M311_Bitcoin_Entry11_Frequency_IHO_SEB

/-!
# SAT population / SEB controller coupling

This module synchronizes the finite, independently verified SAT population
with the existing Channel 37 / IHO / SEB controller. The controller must be
admissible at the source and make an SEB-admissible transition at each
population step. The population transition remains the source of strict
progress; the currently formalized SEB controller is not asserted to derive
CNF clauses, choose assignments, or cause SAT progress.

This is an explicit product coupling and a safe integration boundary. A
stronger causal Information-Lagrangian / Newton-Rotor law still requires its
exact source equations and a proof connecting its state to formula-derived
population updates.
-/

namespace M311
namespace Complexity
namespace SAT

open M311.Bitcoin.Entry11

/-- Product state: independently checked SAT population plus SEB controller. -/
structure SEBCoupledState {n : ℕ} (f : CNF n) where
  population : PopulationState f
  controller : FrequencyState

/--
Normalize a controller's mode and multiplier at its current frequency.
Frequency, cycle, and IHO coordinate are retained exactly.
-/
def normalizeSEBController (s : FrequencyState) : FrequencyState :=
  { s with
    mode := nextMode s.mode s.frequency
    multiplier := modeMultiplier (nextMode s.mode s.frequency) }

/-- Every admissible controller has a one-step SEB-normalization transition. -/
theorem normalizeSEBController_is_transition (s : FrequencyState)
    (h : EntryAdmissible s) :
    SEBTransition s (normalizeSEBController s) := by
  refine ⟨le_rfl, ?_, rfl, h.2⟩
  exact ⟨h.1.1, rfl⟩

/-- A coupled nonterminal state has a legal population and SEB transition. -/
def SEBCoupledNonterminal {n : ℕ} {f : CNF n}
    (s : SEBCoupledState f) : Prop :=
  NonterminalPopulation s.population ∧ EntryAdmissible s.controller

/--
One coupled step requires both a verifier-gated population update and an
admissible SEB controller transition.
-/
def SEBCoupledStep {n : ℕ} {f : CNF n}
    (s t : SEBCoupledState f) : Prop :=
  EntryAdmissible s.controller ∧
    PopulationStep s.population t.population ∧
    SEBTransition s.controller t.controller

/-- The product transition is available at every coupled nonterminal state. -/
theorem seb_coupled_nonterminal_has_step {n : ℕ} {f : CNF n}
    (s : SEBCoupledState f)
    (h : SEBCoupledNonterminal s) :
    ∃ t, SEBCoupledStep s t := by
  rcases nonterminal_has_step s.population h.1 with ⟨pNext, hp⟩
  let t : SEBCoupledState f :=
    ⟨pNext, normalizeSEBController s.controller⟩
  exact ⟨t, h.2, hp, normalizeSEBController_is_transition s.controller h.2⟩

/-- Every coupled step strictly decreases the live Boolean population. -/
theorem seb_coupled_population_progress {n : ℕ} {f : CNF n}
    {s t : SEBCoupledState f}
    (h : SEBCoupledStep s t) :
    t.population.remaining.card + 1 = s.population.remaining.card :=
  population_card_decreases h.2.1

/-- A verified SAT witness freezes the population, hence the coupled system. -/
theorem seb_coupled_verified_witness_is_terminal {n : ℕ} {f : CNF n}
    (s t : SEBCoupledState f)
    (h : hasVerifiedWitness f s.population.remaining) :
    ¬ SEBCoupledStep s t := by
  intro hs
  exact (verified_population_has_no_step s.population t.population h) hs.2.1

/-- The SEB component of every coupled step remains entry-admissible. -/
theorem seb_coupled_preserves_controller_admissibility {n : ℕ} {f : CNF n}
    {s t : SEBCoupledState f}
    (h : SEBCoupledStep s t) :
    EntryAdmissible t.controller :=
  seb_preserves_entry_admissible h.2.2

/-- Empty live population in the coupled state certifies UNSAT. -/
theorem seb_coupled_empty_population_is_unsat {n : ℕ} {f : CNF n}
    (s : SEBCoupledState f)
    (h : s.population.remaining = ∅) :
    ¬ IsSAT f :=
  empty_remaining_is_unsat s.population h

end SAT
end Complexity
end M311
