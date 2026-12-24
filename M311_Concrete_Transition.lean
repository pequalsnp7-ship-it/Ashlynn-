import Mathlib

namespace M311.ConcreteTransition

/-!
# Obs-1 Concrete Transition Bridge

This module provides a transparent, executable-style engine state and transition
relation for M-311 / SEB without assuming progress or termination.
Stagnation and self-loops remain representable where the underlying rule permits
them, allowing Obs-2 and Obs-4 to test soundness and progress honestly against
the actual transition mechanics.
-/

abbrev VarId := Nat
abbrev Lit := Int
abbrev Clause := List Lit
abbrev Assignment := List (VarId × Bool)

/-- Typed proof data stored by the engine; checked in Obs-2. -/
inductive ProofStep : Type
  | axiomClause (c : Clause)
  | resolve (c1 c2 : Clause) (pivot : Lit) (resolvent : Clause)
  deriving Repr, DecidableEq

/-- Minimal formula representation for concrete semantic & structural checks. -/
structure Formula where
  numVars : Nat
  clauses : List Clause
  deriving Repr, DecidableEq

/-- Explicit action tag executed during a single concrete engine step. -/
inductive TransitionAction
  | propagate
  | decide (var : VarId) (val : Bool)
  | prune (targetNodeCount : Nat)
  | restart
  | tieBreak
  | emitSATWitness
  | emitUNSATCert
  | stall
  deriving Repr, DecidableEq

/-- Projection of the legacy 5-field SEB / frequency state. -/
structure SEBSnapshot where
  frequency : Nat
  mode : Nat
  multiplier : Nat
  cycle : Nat
  ihoIndex : Nat
  deriving Repr, DecidableEq

/-- Concrete engine state capturing formula, assignment, learned constraints,
    pruning/restart/tie-break counters, and emitted witness/certificate data. -/
structure EngineState where
  formula : Formula
  assignment : Assignment
  learnedClauses : List Clause
  activeNodes : Nat
  restartCount : Nat
  tieBreakStep : Nat
  seb : SEBSnapshot
  satWitness : Option Assignment
  unsatCertSteps : List ProofStep
  halted : Bool
  deriving Repr, DecidableEq

/-- Next-mode rule matching the SEB transition specification. -/
def nextMode (mode : Nat) : Nat :=
  if mode = 0 then 1 else 0

/-- Pure structural pruning step: bounds `activeNodes` without assuming
    semantic preservation or progress (matching `deepPrune` non-increase). -/
def applyPrune (s : EngineState) (targetNodeCount : Nat) : EngineState :=
  let nextNodes := min s.activeNodes targetNodeCount
  { s with
      activeNodes := nextNodes
      tieBreakStep := s.tieBreakStep + 1
      seb := { s.seb with
        cycle := s.seb.cycle + 1
        mode := nextMode s.seb.mode } }

/-- Restart transition: resets working search/tie-break counters while preserving
    `formula`, `learnedClauses`, and `unsatCertSteps`. -/
def applyRestart (s : EngineState) : EngineState :=
  { s with
      assignment := []
      restartCount := s.restartCount + 1
      tieBreakStep := 0
      seb := { s.seb with
        cycle := s.seb.cycle + 1
        mode := nextMode s.seb.mode } }

/-- Deterministic tie-break transition: advances tie-break index and cycle. -/
def applyTieBreak (s : EngineState) : EngineState :=
  { s with
      tieBreakStep := s.tieBreakStep + 1
      seb := { s.seb with
        cycle := s.seb.cycle + 1 } }

/-- Candidate SAT witness emission (does not by itself prove validity;
    `ValidSATWitness` is a separate predicate checked in Obs-2). -/
def applyEmitSATWitness (s : EngineState) : EngineState :=
  { s with
      satWitness := some s.assignment
      halted := true
      seb := { s.seb with cycle := s.seb.cycle + 1 } }

/-- Candidate UNSAT certificate step emission (appends a derivation step;
    soundness in a named proof system is proved in Obs-2). -/
def applyEmitUNSATCert (s : EngineState) (stepDesc : ProofStep := .axiomClause []) : EngineState :=
  { s with
      unsatCertSteps := s.unsatCertSteps ++ [stepDesc]
      halted := true
      seb := { s.seb with cycle := s.seb.cycle + 1 } }

/-- Concrete single-step engine transition function.
    Notice: no strict-progress hypothesis is required or assumed. -/
def stepEngine (s : EngineState) (act : TransitionAction) : EngineState :=
  if s.halted then
    s
  else
    match act with
    | .propagate =>
        { s with
            tieBreakStep := s.tieBreakStep + 1
            seb := { s.seb with cycle := s.seb.cycle + 1 } }
    | .decide v b =>
        { s with
            assignment := (v, b) :: s.assignment
            tieBreakStep := 0
            seb := { s.seb with
              cycle := s.seb.cycle + 1
              mode := nextMode s.seb.mode } }
    | .prune target =>
        applyPrune s target
    | .restart =>
        applyRestart s
    | .tieBreak =>
        applyTieBreak s
    | .emitSATWitness =>
        applyEmitSATWitness s
    | .emitUNSATCert =>
        applyEmitUNSATCert s
    | .stall =>
        s

/-- Relational view of `stepEngine` for simulation / refinement proofs. -/
inductive EngineStep (φ : Formula) : EngineState → TransitionAction → EngineState → Prop
  | step_intro (s : EngineState) (act : TransitionAction) :
      s.formula = φ →
      EngineStep φ s act (stepEngine s act)

/-- Abstract SEB transition predicate (nondecreasing cycle + `nextMode` on active steps). -/
def SEBStepRel (prev next : SEBSnapshot) : Prop :=
  prev.cycle ≤ next.cycle ∧
  (next.mode = prev.mode ∨ next.mode = nextMode prev.mode)

/-- Refinement / simulation bridge: every concrete `EngineStep` on `φ` projects to a
    valid `SEBStepRel` transition on `seb`, without claiming strict descent. -/
theorem engine_step_refines_seb
    (φ : Formula) (s s' : EngineState) (act : TransitionAction)
    (hStep : EngineStep φ s act s') :
    SEBStepRel s.seb s'.seb := by
  cases hStep with
  | step_intro hFormula =>
    unfold SEBStepRel
    by_cases hHalt : s.halted = true
    · simp [stepEngine, hHalt]
    · cases act <;> simp [stepEngine, hHalt, applyPrune, applyRestart,
        applyTieBreak, applyEmitSATWitness, applyEmitUNSATCert, nextMode]

/-- Pruning never increases active node count (fidelity to `deepPrune` non-increase). -/
theorem prune_nonincreasing_nodes (s : EngineState) (target : Nat) :
    (applyPrune s target).activeNodes ≤ s.activeNodes := by
  exact Nat.min_le_left s.activeNodes target

/-- Witness that stagnation / self-loop remains possible in `stepEngine` when
    `.stall` or `.halted` occurs, so unconditional strict rank decrease is false
    without a progress or non-stagnation characterization. -/
theorem stall_is_stationary (s : EngineState) :
    stepEngine s .stall = s := by
  simp [stepEngine]

/-- Formula preservation across any `EngineStep` on `φ`. -/
theorem engine_step_preserves_formula
    (φ : Formula) (s s' : EngineState) (act : TransitionAction)
    (hStep : EngineStep φ s act s') :
    s'.formula = φ := by
  cases hStep with
  | step_intro hFormula =>
      by_cases hHalt : s.halted = true
      · simp [stepEngine, hHalt, hFormula]
      · cases act <;>
          simp [stepEngine, hHalt, hFormula, applyPrune, applyRestart,
            applyTieBreak, applyEmitSATWitness, applyEmitUNSATCert]

end M311.ConcreteTransition
