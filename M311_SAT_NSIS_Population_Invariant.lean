import M311_SAT_Witness_Verifier
import M311_SAT_NSIS_Execution_Invariants

/-!
# Ashlynn NSIS: 100-lane population survival invariant

This is the formal selection contract implemented by the island engine:
each lane retains its best-scoring member as an elite and fills the remaining
slots with offspring/resampled candidates. The theorem is deliberately about
fitness dominance, not a false claim that mutation guarantees a satisfying
assignment. It is the invariant needed to compose selection across generations.

The proof assumes only that the selected elite is a maximum-fitness member
of its source lane. A separate Python-to-Lean refinement proof for the
runtime sorting/selection code remains a distinct obligation.
-/

namespace M311
namespace Complexity
namespace SAT
namespace NSISPopulation

open NSISExecution

/-- Number of original CNF clauses satisfied by an assignment. -/
def clauseFitness {n : Nat} (f : CNF n) (a : Assignment n) : Nat :=
  (f.filter (fun c => evalClause a c)).length

/-- Exactly one list of live candidates per one of the 100 lanes. -/
abbrev Population (n : Nat) := Fin laneCount → List (Assignment n)

/-- Offspring and diversity-repaired candidates are supplied by each lane's
    variation operators; elite retention is applied before those candidates. -/
def eliteStep {n : Nat} (old : Population n)
    (elite : Fin laneCount → Assignment n)
    (offspring : Fin laneCount → List (Assignment n)) : Population n :=
  fun lane => elite lane :: offspring lane

/-- The selected elite belongs to its source lane and dominates every member
    of that lane under the original-CNF clause fitness. -/
def IsLaneElite {n : Nat} (f : CNF n) (old : Population n)
    (elite : Fin laneCount → Assignment n) : Prop :=
  ∀ lane, elite lane ∈ old lane ∧
    ∀ candidate, candidate ∈ old lane →
      clauseFitness f candidate ≤ clauseFitness f (elite lane)

/-- A new population dominates an old one when every old candidate has a
    survivor in the same lane with at least as much original-clause fitness. -/
def Dominates {n : Nat} (f : CNF n)
    (old new : Population n) : Prop :=
  ∀ lane candidate, candidate ∈ old lane →
    ∃ survivor, survivor ∈ new lane ∧
      clauseFitness f candidate ≤ clauseFitness f survivor

theorem eliteStep_retains_each_elite {n : Nat}
    (old : Population n)
    (elite : Fin laneCount → Assignment n)
    (offspring : Fin laneCount → List (Assignment n))
    (lane : Fin laneCount) :
    elite lane ∈ eliteStep old elite offspring lane := by
  simp [eliteStep]

/-- Core one-generation theorem: a maximum-fitness elite preserves a
    same-lane survivor at least as fit as every previous candidate. -/
theorem eliteStep_dominates {n : Nat} (f : CNF n)
    (old : Population n)
    (elite : Fin laneCount → Assignment n)
    (offspring : Fin laneCount → List (Assignment n))
    (hElite : IsLaneElite f old elite) :
    Dominates f old (eliteStep old elite offspring) := by
  intro lane candidate hCandidate
  refine ⟨elite lane, eliteStep_retains_each_elite old elite offspring lane, ?_⟩
  exact (hElite lane).2 candidate hCandidate

/-- Run-41 innovation is injected as the first non-elite offspring in every
    lane. The probe flips the scheduled free Boolean coordinate of that
    lane's best member; the ordinary genetic offspring remain behind it. -/
def innovationStep {n d : Nat} (old : Population n)
    (elite : Fin laneCount → Assignment n)
    (offspring : Fin laneCount → List (Assignment n))
    (free : Fin d → Fin n) (hd : 0 < d) (generation : Nat) :
    Population n :=
  eliteStep old elite
    (fun lane =>
      probeAssignment (elite lane) (scheduledCoordinate free hd generation)
        :: offspring lane)

/-- Every lane carries its deterministic innovation probe into the next
    generation's evaluated population. -/
theorem innovationStep_injects_probe {n d : Nat}
    (old : Population n)
    (elite : Fin laneCount → Assignment n)
    (offspring : Fin laneCount → List (Assignment n))
    (free : Fin d → Fin n) (hd : 0 < d) (generation : Nat)
    (lane : Fin laneCount) :
    probeAssignment (elite lane) (scheduledCoordinate free hd generation) ∈
      innovationStep old elite offspring free hd generation lane := by
  simp [innovationStep, eliteStep]

/-- The injected candidate differs from its parent at exactly the scheduled
    coordinate, while all other coordinates are unchanged. -/
theorem innovationStep_flips_scheduled_coordinate {n d : Nat}
    (elite : Fin laneCount → Assignment n)
    (free : Fin d → Fin n) (hd : 0 < d) (generation : Nat)
    (lane : Fin laneCount) :
    probeAssignment (elite lane) (scheduledCoordinate free hd generation)
        (scheduledCoordinate free hd generation) ≠
      elite lane (scheduledCoordinate free hd generation) := by
  exact probe_changes_scheduled_bit _ _

/-- Across one complete cyclic schedule, every designated free coordinate
    is selected for a deterministic innovation probe. -/
theorem innovation_cycle_covers_each_free_coordinate {n d : Nat}
    (elite : Nat → Fin laneCount → Assignment n)
    (free : Fin d → Fin n) (hd : 0 < d)
    (lane : Fin laneCount) (i : Fin d) :
    ∃ generation, generation < d ∧
      probeAssignment (elite generation lane)
        (scheduledCoordinate free hd generation) (free i) ≠
        elite generation lane (free i) := by
  obtain ⟨generation, hgeneration, hcoordinate⟩ :=
    every_free_coordinate_is_scheduled free hd i
  refine ⟨generation, hgeneration, ?_⟩
  rw [hcoordinate]
  exact probe_changes_scheduled_bit _ _

/-- The genetic/innovation generation preserves the elite dominance
    invariant while also injecting the scheduled Run-41 probe. -/
theorem innovationStep_dominates {n d : Nat} (f : CNF n)
    (old : Population n)
    (elite : Fin laneCount → Assignment n)
    (offspring : Fin laneCount → List (Assignment n))
    (free : Fin d → Fin n) (hd : 0 < d) (generation : Nat)
    (hElite : IsLaneElite f old elite) :
    Dominates f old (innovationStep old elite offspring free hd generation) := by
  intro lane candidate hCandidate
  refine ⟨elite lane, ?_, (hElite lane).2 candidate hCandidate⟩
  simp [innovationStep, eliteStep]

theorem dominates_trans {n : Nat} (f : CNF n)
    (first second third : Population n)
    (hFirst : Dominates f first second)
    (hSecond : Dominates f second third) :
    Dominates f first third := by
  intro lane candidate hCandidate
  obtain ⟨middle, hMiddle, hScoreMiddle⟩ :=
    hFirst lane candidate hCandidate
  obtain ⟨last, hLast, hScoreLast⟩ :=
    hSecond lane middle hMiddle
  exact ⟨last, hLast, Nat.le_trans hScoreMiddle hScoreLast⟩

/-- Reflexive dominance, useful for zero-generation execution. -/
theorem dominates_refl {n : Nat} (f : CNF n)
    (population : Population n) :
    Dominates f population population := by
  intro lane candidate hCandidate
  exact ⟨candidate, hCandidate, Nat.le_refl _⟩

/-- The 100-lane invariant: no candidate disappears without a same-lane
    survivor whose original-CNF fitness is at least as high. -/
theorem all_100_lanes_preserve_fitness {n : Nat} (f : CNF n)
    (old new : Population n) (h : Dominates f old new)
    (lane : Fin 100) (candidate : Assignment n)
    (hCandidate : candidate ∈ old lane) :
    ∃ survivor, survivor ∈ new lane ∧
      clauseFitness f candidate ≤ clauseFitness f survivor :=
  h lane candidate hCandidate

/-- Any lane-local best score is nondecreasing after an elite generation:
every old candidate has a dominating survivor in that same lane. -/
theorem lane_best_never_regresses {n : Nat} (f : CNF n)
    (old : Population n)
    (elite : Fin laneCount → Assignment n)
    (offspring : Fin laneCount → List (Assignment n))
    (hElite : IsLaneElite f old elite)
    (lane : Fin laneCount) (candidate : Assignment n)
    (hCandidate : candidate ∈ old lane) :
    ∃ survivor, survivor ∈ eliteStep old elite offspring lane ∧
      clauseFitness f candidate ≤ clauseFitness f survivor :=
  eliteStep_dominates f old elite offspring hElite lane candidate hCandidate

/-- If a lane already contains a maximum-score candidate, the elite retained
    by this selection contract has at least that score. -/
theorem lane_elite_preserves_lane_maximum {n : Nat} (f : CNF n)
    (old : Population n)
    (elite : Fin laneCount → Assignment n)
    (offspring : Fin laneCount → List (Assignment n))
    (hElite : IsLaneElite f old elite)
    (lane : Fin laneCount) (candidate : Assignment n)
    (hCandidate : candidate ∈ old lane) :
    clauseFitness f candidate ≤ clauseFitness f (elite lane) :=
  (hElite lane).2 candidate hCandidate


/-- Filtering cannot increase list length. -/
theorem filter_length_le {α : Type} (p : α → Bool) (xs : List α) :
    (xs.filter p).length ≤ xs.length := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
      cases hp : p x with
      | false =>
          simp only [List.filter_cons, hp, List.length_cons]
          exact Nat.le_trans ih (Nat.le_succ _)
      | true =>
          simp only [List.filter_cons, hp, List.length_cons]
          exact Nat.succ_le_succ ih

/-- If every list element passes a Boolean predicate, filtering is identity. -/
theorem filter_eq_self_of_forall {α : Type} (p : α → Bool)
    (xs : List α) (h : ∀ x, x ∈ xs → p x = true) :
    xs.filter p = xs := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
      have hx : p x = true := h x (by simp)
      have htail : ∀ y, y ∈ xs → p y = true := by
        intro y hy
        exact h y (by simp [hy])
      simp [List.filter_cons, hx, ih htail]

/-- If filtering keeps the full list length, every element passed. -/
theorem filter_length_eq_length_implies_forall {α : Type}
    (p : α → Bool) (xs : List α)
    (h : (xs.filter p).length = xs.length) :
    ∀ x, x ∈ xs → p x = true := by
  induction xs with
  | nil =>
      intro x hx
      simp at hx
  | cons head tail ih =>
      have hhead : p head = true := by
        cases hp : p head with
        | false =>
            have hle := filter_length_le p tail
            simp [List.filter_cons, hp] at h
            omega
        | true => rfl
      have htail : (tail.filter p).length = tail.length := by
        simp [List.filter_cons, hhead] at h
        exact Nat.succ.inj h
      intro x hx
      simp only [List.mem_cons] at hx
      rcases hx with rfl | hx
      · exact hhead
      · exact ih htail x hx

/-- Original-clause fitness reaches the formula length exactly when the
    independent original-CNF witness checker accepts the assignment. -/
theorem clauseFitness_eq_length_iff {n : Nat}
    (f : CNF n) (a : Assignment n) :
    clauseFitness f a = f.length ↔ checkWitness f a = true := by
  constructor
  · intro hfull
    have hall := filter_length_eq_length_implies_forall
      (fun c => evalClause a c) f hfull
    change evalCNF a f = true
    exact List.all_eq_true.mpr hall
  · intro haccepted
    have hsemantic : CNFSatisfied a f :=
      witness_checker_sound f a haccepted
    have hall : ∀ c, c ∈ f → evalClause a c = true := by
      intro c hc
      exact (evalClause_correct a c).2 (hsemantic c hc)
    have hfilter := filter_eq_self_of_forall
      (fun c => evalClause a c) f hall
    simp [clauseFitness, hfilter]

/-- The fitness of any assignment is bounded by the number of source clauses. -/
theorem clauseFitness_le_clause_count {n : Nat}
    (f : CNF n) (a : Assignment n) :
    clauseFitness f a ≤ f.length :=
  filter_length_le (fun c => evalClause a c) f

/-- Elitist selection cannot discard a verified SAT witness already present
    in its lane: a maximum-fitness elite must itself pass the original checker. -/
theorem elite_preserves_verified_witness {n : Nat} (f : CNF n)
    (old : Population n)
    (elite : Fin laneCount → Assignment n)
    (hElite : IsLaneElite f old elite)
    (lane : Fin laneCount) (candidate : Assignment n)
    (hCandidate : candidate ∈ old lane)
    (hVerified : checkWitness f candidate = true) :
    checkWitness f (elite lane) = true := by
  have hCandidateFull : clauseFitness f candidate = f.length :=
    (clauseFitness_eq_length_iff f candidate).2 hVerified
  have hEliteDominates :=
    (hElite lane).2 candidate hCandidate
  have hEliteBound := clauseFitness_le_clause_count f (elite lane)
  have hEliteFull : clauseFitness f (elite lane) = f.length :=
    Nat.le_antisymm hEliteBound (by omega)
  exact (clauseFitness_eq_length_iff f (elite lane)).1 hEliteFull

/-- The accepted elite is retained verbatim in the next generation. -/
theorem verified_witness_survives_elite_generation {n : Nat}
    (f : CNF n) (old : Population n)
    (elite : Fin laneCount → Assignment n)
    (offspring : Fin laneCount → List (Assignment n))
    (hElite : IsLaneElite f old elite)
    (lane : Fin laneCount) (candidate : Assignment n)
    (hCandidate : candidate ∈ old lane)
    (hVerified : checkWitness f candidate = true) :
    ∃ survivor, survivor ∈ eliteStep old elite offspring lane ∧
      checkWitness f survivor = true := by
  refine ⟨elite lane, eliteStep_retains_each_elite old elite offspring lane, ?_⟩
  exact elite_preserves_verified_witness f old elite hElite lane
    candidate hCandidate hVerified

#print axioms eliteStep_retains_each_elite
#print axioms eliteStep_dominates
#print axioms dominates_trans
#print axioms dominates_refl
#print axioms all_100_lanes_preserve_fitness
#print axioms lane_best_never_regresses
#print axioms lane_elite_preserves_lane_maximum

#print axioms filter_length_le
#print axioms filter_eq_self_of_forall
#print axioms filter_length_eq_length_implies_forall
#print axioms clauseFitness_eq_length_iff
#print axioms clauseFitness_le_clause_count
#print axioms elite_preserves_verified_witness
#print axioms verified_witness_survives_elite_generation

#print axioms M311.Complexity.SAT.NSISPopulation.innovationStep_injects_probe
#print axioms M311.Complexity.SAT.NSISPopulation.innovationStep_flips_scheduled_coordinate
#print axioms M311.Complexity.SAT.NSISPopulation.innovation_cycle_covers_each_free_coordinate
#print axioms M311.Complexity.SAT.NSISPopulation.innovationStep_dominates


end NSISPopulation
end SAT
end Complexity
end M311
