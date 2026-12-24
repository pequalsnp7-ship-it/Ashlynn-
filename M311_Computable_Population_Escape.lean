import Mathlib.Data.Finset.Basic
import Mathlib.Data.List.Basic

namespace Ashlynn.M311.CoupledPopulation

/-! # Computable coordinated population escape

A single-file, executable reference transition.  It distinguishes verified
witnesses, strict energy descent, and finite-neighborhood obstructions.
A local obstruction is not an UNSAT certificate and this module does not
claim universal SAT reachability or polynomial runtime.
-/

/-! ## 1. Boolean formula and independent verifier -/

abbrev VarIdx := Nat
abbrev ClauseIdx := Nat
abbrev Assignment := VarIdx → Bool

structure Literal where
  var : VarIdx
  neg : Bool
deriving DecidableEq, Repr

structure CNF where
  numVars : Nat
  clauses : List (List Literal)
deriving Repr

def literalValue (a : Assignment) (l : Literal) : Bool :=
  if l.neg then !(a l.var) else a l.var

def checkWitness (F : CNF) (a : Assignment) : Bool :=
  F.clauses.all fun c => c.any (literalValue a)

def unsatEnergy (F : CNF) (a : Assignment) : Nat :=
  (F.clauses.filter fun c => !(c.any (literalValue a))).length

/-! ## 2. Formula-derived coordinated moves -/

structure CoordMove (F : CNF) where
  vars : Finset VarIdx
  inBounds : ∀ v ∈ vars, v < F.numVars
  sourceClauses : Finset ClauseIdx
  nonEmpty : vars.Nonempty

def applyCoordMove (F : CNF) (m : CoordMove F) (a : Assignment) : Assignment :=
  fun v => if v ∈ m.vars then !(a v) else a v

def clauseAt (F : CNF) (i : Nat) : List Literal :=
  F.clauses[i]!

/-- Every source clause is in range and currently unsatisfied; every moved
variable occurs in at least one declared source clause. -/
def IsFormulaDerived (F : CNF) (a : Assignment) (m : CoordMove F) : Prop :=
  (∀ i ∈ m.sourceClauses,
    i < F.clauses.length ∧ (clauseAt F i).any (literalValue a) = false) ∧
  (∀ v ∈ m.vars,
    ∃ i ∈ m.sourceClauses,
      ∃ l ∈ clauseAt F i, l.var = v)

structure EscapeMoveSet (F : CNF) (a : Assignment) (k : Nat) where
  moves : List (CoordMove F)
  allArityLe : ∀ m ∈ moves, m.vars.card ≤ k
  allDerived : ∀ m ∈ moves, IsFormulaDerived F a m

def moveImprovesOrHits (F : CNF) (a : Assignment) (m : CoordMove F) : Prop :=
  checkWitness F (applyCoordMove F m a) = true ∨
  unsatEnergy F (applyCoordMove F m a) < unsatEnergy F a

/-- Boolean predicate used by the executable list scan. -/
def moveImprovesOrHitsBool (F : CNF) (a : Assignment) (m : CoordMove F) : Bool :=
  let a' := applyCoordMove F m a
  checkWitness F a' || decide (unsatEnergy F a' < unsatEnergy F a)

theorem moveImprovesOrHitsBool_iff
    (F : CNF) (a : Assignment) (m : CoordMove F) :
    moveImprovesOrHitsBool F a m = true ↔ moveImprovesOrHits F a m := by
  simp [moveImprovesOrHitsBool, moveImprovesOrHits]

/-! ## 3. Computable candidate scan and bridge lemmas -/

def findImprovingMove (F : CNF) (a : Assignment) :
    List (CoordMove F) → Option (CoordMove F)
  | [] => none
  | m :: rest =>
      if moveImprovesOrHitsBool F a m then some m
      else findImprovingMove F a rest

theorem findImprovingMove_some
    {F : CNF} {a : Assignment} {moves : List (CoordMove F)}
    {m : CoordMove F}
    (hFind : findImprovingMove F a moves = some m) :
    m ∈ moves ∧ moveImprovesOrHits F a m := by
  induction moves with
  | nil =>
      simp [findImprovingMove] at hFind
  | cons head tail ih =>
      simp only [findImprovingMove] at hFind
      by_cases hGood : moveImprovesOrHitsBool F a head = true
      · simp [hGood] at hFind
        injection hFind with hEq
        subst m
        exact ⟨by simp, (moveImprovesOrHitsBool_iff F a head).mp hGood⟩
      · have hFalse : moveImprovesOrHitsBool F a head = false := by
          cases hb : moveImprovesOrHitsBool F a head with
          | false => rfl
          | true => exact False.elim (hGood hb)
        simp [hFalse] at hFind
        obtain ⟨hMem, hImp⟩ := ih hFind
        exact ⟨by simp [hMem], hImp⟩

theorem findImprovingMove_none
    {F : CNF} {a : Assignment} {moves : List (CoordMove F)}
    (hNone : findImprovingMove F a moves = none) :
    ∀ m ∈ moves, ¬ moveImprovesOrHits F a m := by
  induction moves with
  | nil =>
      intro m hm
      simp at hm
  | cons head tail ih =>
      simp only [findImprovingMove] at hNone
      by_cases hGood : moveImprovesOrHitsBool F a head = true
      · simp [hGood] at hNone
      · have hFalse : moveImprovesOrHitsBool F a head = false := by
          cases hb : moveImprovesOrHitsBool F a head with
          | false => rfl
          | true => exact False.elim (hGood hb)
        simp [hFalse] at hNone
        intro m hm hImp
        simp only [List.mem_cons] at hm
        rcases hm with hHead | hTail
        · subst m
          have hBool := (moveImprovesOrHitsBool_iff F a head).mpr hImp
          rw [hFalse] at hBool
          cases hBool
        · exact ih hNone m hTail hImp

/-! ## 4. Population state and role update -/

structure M311State (F : CNF) (n : Nat) where
  roles : Fin n → Assignment
  bitSize : Nat
  bitSize_ok :
    bitSize ≤ (F.numVars + 1) * (F.clauses.length + 1)

def updateRole (F : CNF) {n : Nat}
    (s : M311State F n) (idx : Fin n) (a' : Assignment) :
    M311State F n :=
  { roles := fun i => if i = idx then a' else s.roles i
    bitSize := s.bitSize
    bitSize_ok := s.bitSize_ok }

theorem updateRole_selected (F : CNF) {n : Nat}
    (s : M311State F n) (idx : Fin n) (a' : Assignment) :
    (updateRole F s idx a').roles idx = a' := by
  simp [updateRole]

theorem updateRole_frame (F : CNF) {n : Nat}
    (s : M311State F n) (idx other : Fin n) (a' : Assignment)
    (hNe : other ≠ idx) :
    (updateRole F s idx a').roles other = s.roles other := by
  simp [updateRole, hNe]

theorem updateRole_preserves_bitSize (F : CNF) {n : Nat}
    (s : M311State F n) (idx : Fin n) (a' : Assignment) :
    (updateRole F s idx a').bitSize ≤
      (F.numVars + 1) * (F.clauses.length + 1) :=
  (updateRole F s idx a').bitSize_ok

theorem updateRole_preserves_other_witness (F : CNF) {n : Nat}
    (s : M311State F n) (idx other : Fin n) (a' : Assignment)
    (hNe : other ≠ idx)
    (hOk : checkWitness F (s.roles other) = true) :
    checkWitness F ((updateRole F s idx a').roles other) = true := by
  rw [updateRole_frame F s idx other a' hNe]
  exact hOk

/-! ## 5. Typed obstruction and transition outcomes -/

inductive ObstructionTag (F : CNF) (a : Assignment) (k : Nat)
    (moves : List (CoordMove F)) where
  | localMin (energy : Nat) (positive : 0 < energy)
      (noImprove : ∀ m ∈ moves, ¬ moveImprovesOrHits F a m)
  | budgetExhausted (stepsUsed : Nat)

inductive PopulationStepOutcome (F : CNF) {n : Nat}
    (s : M311State F n) (k : Nat) (moves : List (CoordMove F)) where
  | witness (role : Fin n) (state : M311State F n)
      (valid : checkWitness F (state.roles role) = true)
  | advance (role : Fin n) (move : CoordMove F)
      (state : M311State F n)
      (updated : state.roles role =
        applyCoordMove F move (s.roles role))
      (energyDrop : unsatEnergy F (state.roles role) <
        unsatEnergy F (s.roles role))
  | obstructed (role : Fin n)
      (tag : ObstructionTag F (s.roles role) k moves)

/-! ## 6. Fully computable population selector -/

/-- Scans the finite generated move list. It uses no Classical.choose and
has no noncomputable declaration. -/
def selectPopulationMove (F : CNF) {n : Nat}
    (s : M311State F n) (roleIdx : Fin n) (k : Nat)
    (ms : EscapeMoveSet F (s.roles roleIdx) k) :
    PopulationStepOutcome F s k ms.moves :=
  let a := s.roles roleIdx
  if hW : checkWitness F a = true then
    PopulationStepOutcome.witness roleIdx s hW
  else
    match hFind : findImprovingMove F a ms.moves with
    | some m =>
        let a' := applyCoordMove F m a
        let s' := updateRole F s roleIdx a'
        if hHit : checkWitness F a' = true then
          PopulationStepOutcome.witness roleIdx s'
            (by simpa [s', updateRole] using hHit)
        else
          have hImp : moveImprovesOrHits F a m :=
            (findImprovingMove_some hFind).2
          have hDrop : unsatEnergy F a' < unsatEnergy F a := by
            rcases hImp with hWitness | hDecrease
            · exact False.elim (hHit hWitness)
            · exact hDecrease
          exact PopulationStepOutcome.advance roleIdx m s'
            (by simp [s', updateRole, a'])
            (by simpa [s', updateRole, a'] using hDrop)
    | none =>
        have hNoImprove : ∀ m ∈ ms.moves, ¬ moveImprovesOrHits F a m :=
          findImprovingMove_none hFind
        if hPos : 0 < unsatEnergy F a then
          PopulationStepOutcome.obstructed roleIdx
            (ObstructionTag.localMin (unsatEnergy F a) hPos hNoImprove)
        else
          PopulationStepOutcome.obstructed roleIdx
            (ObstructionTag.budgetExhausted 0)

/-! ## 7. Certified local-neighborhood statement -/

theorem localMin_excludes_all_generated_improvements
    (F : CNF) (a : Assignment) (k : Nat)
    (moves : List (CoordMove F)) (energy : Nat)
    (hEnergy : unsatEnergy F a = energy)
    (hPositive : 0 < energy)
    (hNone : ∀ m ∈ moves, ¬ moveImprovesOrHits F a m) :
    0 < unsatEnergy F a ∧
    ∀ m ∈ moves,
      checkWitness F (applyCoordMove F m a) = false ∧
      unsatEnergy F a ≤ unsatEnergy F (applyCoordMove F m a) := by
  constructor
  · simpa [hEnergy] using hPositive
  · intro m hm
    have hNo := hNone m hm
    unfold moveImprovesOrHits at hNo
    constructor
    · by_contra hNotFalse
      have hTrue : checkWitness F (applyCoordMove F m a) = true := by
        cases hCheck : checkWitness F (applyCoordMove F m a) with
        | false => exact False.elim (hNotFalse hCheck)
        | true => rfl
      exact hNo (Or.inl hTrue)
    · exact Nat.le_of_not_gt (fun hDrop => hNo (Or.inr hDrop))

/-! ## 8. Scope boundary

This module gives an executable finite-neighborhood selector and local
transition certificates. It does not prove that a fixed-arity move family
escapes every satisfiable local minimum, does not provide a sound UNSAT
certificate checker, and does not prove polynomial total runtime.
-/

end Ashlynn.M311.CoupledPopulation
