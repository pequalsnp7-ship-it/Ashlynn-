import Mathlib
import M311_Concrete_Transition
import M311_TopoGate
import M311_Obs2_Soundness

namespace M311.EnginePluckerBridge

open M311.ConcreteTransition
open M311.TopoGate
open M311.Obs2Soundness

/-!
# Engine-to-Plücker Bridge with Formula-Length Bound & Progress Obligation

Connects EngineState to six Plücker coordinates with an explicit magnitude
cap derived from formula length/size, and states the non-terminal strict
progress obligation without altering the unrestricted stepEngine baseline.

This is an interface/obligation module: it does not assert that the arbitrary
stepPlucker, bound polynomial, or rank function already satisfy the obligations.
-/

structure PluckerCoords where
  p01 : Int
  p02 : Int
  p03 : Int
  p23 : Int
  p31 : Int
  p12 : Int
  deriving Repr, DecidableEq

def kleinQuadric (v : PluckerCoords) : Prop :=
  v.p01 * v.p23 + v.p02 * v.p31 + v.p03 * v.p12 = 0

def coordMagLe (x : Int) (cap : Nat) : Prop :=
  x.natAbs ≤ cap

def pluckerMagLe (v : PluckerCoords) (cap : Nat) : Prop :=
  coordMagLe v.p01 cap ∧
  coordMagLe v.p02 cap ∧
  coordMagLe v.p03 cap ∧
  coordMagLe v.p23 cap ∧
  coordMagLe v.p31 cap ∧
  coordMagLe v.p12 cap

structure QuadPoly where
  c0 : Nat
  c1 : Nat
  c2 : Nat
  deriving Repr, DecidableEq

def QuadPoly.eval (p : QuadPoly) (n : Nat) : Nat :=
  p.c0 + p.c1 * n + p.c2 * (n * n)

def formulaEncodedLen (φ : Formula) : Nat :=
  φ.numVars + φ.clauses.length

def coordBound (boundPoly : QuadPoly) (φ : Formula) : Nat :=
  boundPoly.eval (formulaEncodedLen φ)

structure BridgedEngineState (φ : Formula) where
  engine : EngineState
  plucker : PluckerCoords
  formula_eq : engine.formula = φ
  deriving Repr

def BridgedInvariant
    (boundPoly rankPoly : QuadPoly)
    (rankFn : ∀ {φ : Formula}, BridgedEngineState φ → Nat)
    {φ : Formula}
    (st : BridgedEngineState φ) : Prop :=
  kleinQuadric st.plucker ∧
  pluckerMagLe st.plucker (coordBound boundPoly φ) ∧
  rankFn st ≤ rankPoly.eval (formulaEncodedLen φ)

def stepBridged {φ : Formula}
    (stepPlucker : EngineState → TransitionAction → PluckerCoords → PluckerCoords)
    (st : BridgedEngineState φ)
    (act : TransitionAction) : BridgedEngineState φ :=
  let nextEngine := stepEngine st.engine act
  let nextPlucker := stepPlucker st.engine act st.plucker
  { engine := nextEngine
    plucker := nextPlucker
    formula_eq := by
      have hStep : EngineStep φ st.engine act nextEngine :=
        EngineStep.step_intro st.engine act st.formula_eq
      exact engine_step_preserves_formula φ st.engine nextEngine act hStep }

def NonTerminalStrictProgress
    (D : Formula → Prop)
    (boundPoly rankPoly : QuadPoly)
    (rankFn : ∀ {φ : Formula}, BridgedEngineState φ → Nat)
    (stepPlucker : EngineState → TransitionAction → PluckerCoords → PluckerCoords) : Prop :=
  ∀ (φ : Formula) (st : BridgedEngineState φ) (act : TransitionAction),
    D φ →
    st.engine.halted = false →
    BridgedInvariant boundPoly rankPoly rankFn st →
    let st' := stepBridged stepPlucker st act
    st'.engine.halted = false →
    rankFn st' < rankFn st

theorem bridged_initial_rank_bound
    (boundPoly rankPoly : QuadPoly)
    (rankFn : ∀ {φ : Formula}, BridgedEngineState φ → Nat)
    {φ : Formula}
    (st0 : BridgedEngineState φ)
    (hInv : BridgedInvariant boundPoly rankPoly rankFn st0) :
    rankFn st0 ≤ rankPoly.eval (formulaEncodedLen φ) :=
  hInv.2.2

theorem bridged_step_strict_decrease
    (D : Formula → Prop)
    (boundPoly rankPoly : QuadPoly)
    (rankFn : ∀ {φ : Formula}, BridgedEngineState φ → Nat)
    (stepPlucker : EngineState → TransitionAction → PluckerCoords → PluckerCoords)
    (hProg : NonTerminalStrictProgress D boundPoly rankPoly rankFn stepPlucker)
    (φ : Formula) (st : BridgedEngineState φ) (act : TransitionAction)
    (hD : D φ)
    (hNotHalted : st.engine.halted = false)
    (hInv : BridgedInvariant boundPoly rankPoly rankFn st)
    (hNextNotHalted : (stepBridged stepPlucker st act).engine.halted = false) :
    rankFn (stepBridged stepPlucker st act) < rankFn st :=
  hProg φ st act hD hNotHalted hInv hNextNotHalted

end M311.EnginePluckerBridge
